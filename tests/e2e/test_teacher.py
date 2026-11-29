"""Teacher workspace, student progress sharing, and knowledge base consistency in the browser."""
from __future__ import annotations

import json
import sys

import httpx

from helpers import PASSCODE, ROOT, kavya_to_plan, open_app, open_teacher, wait_for_sync

sys.path.insert(0, str(ROOT / "scripts"))
from export_kb import EXPORT_JS  # noqa: E402

SIZES = {"phone": {"width": 390, "height": 844}, "laptop": {"width": 1280, "height": 800}}


def reset(server):
    httpx.post(server + "/api/reset", headers={"X-Demo-Passcode": PASSCODE})


def test_kb_matches_the_engine(page, server):
    open_app(page, server)
    live = page.evaluate(EXPORT_JS)
    saved = json.loads((ROOT / "app" / "data" / "kb.json").read_text(encoding="utf-8"))
    saved.pop("_note")
    assert live == saved, "app/data/kb.json is out of date: run python scripts/export_kb.py"


def test_home_page_then_sign_in(page, server, shot):
    """A teacher who isn't signed in lands on the home page; Sign in opens the class-code box."""
    reset(server)
    page.set_viewport_size(SIZES["laptop"])
    page.goto(server + "/teacher/")
    page.wait_for_selector("#home h1")
    assert page.is_hidden("#app") and page.is_hidden("#signin")
    assert page.locator("#home").inner_text().splitlines() == ["OpenPath for teachers", "Sign in"]
    shot(page, "teacher-laptop-home")
    page.click("#home [data-signin]")
    page.wait_for_selector("#signinForm")
    assert page.is_visible("#signin")
    assert page.locator("#code").evaluate("el => el === document.activeElement")
    page.keyboard.press("Shift+Tab")
    assert page.locator("#signinClose").evaluate("el => el === document.activeElement")
    page.keyboard.press("Shift+Tab")
    assert page.locator("#signinForm button[type=submit]").evaluate("el => el === document.activeElement")
    page.keyboard.press("Escape")
    assert page.is_hidden("#signin")
    assert page.locator("#home [data-signin]").evaluate("el => el === document.activeElement")
    page.click("#home [data-signin]")
    page.fill("#code", "000000")
    page.click("#signinForm button[type=submit]")
    page.wait_for_selector("#signinMsg:not([hidden])")
    assert "not right" in page.inner_text("#signinMsg")
    page.fill("#code", PASSCODE)
    page.click("#signinForm button[type=submit]")
    page.wait_for_selector("#v-overview .figs")
    assert page.is_hidden("#home")
    assert page.locator("#updated").count() == 0
    figs = page.inner_text("#v-overview .figs")
    assert "21 of 25" in figs and "chose a path" in figs
    page.reload()                                              # stays signed in
    page.wait_for_selector("#v-overview .figs")
    page.click("#signout")
    page.wait_for_selector("#home h1")
    assert page.is_hidden("#app")


def test_home_page_at_phone_size(browser, server, shot):
    ctx = browser.new_context(viewport=SIZES["phone"], device_scale_factor=1, color_scheme="dark")
    p = ctx.new_page()
    p.goto(server + "/teacher/")
    p.wait_for_selector("#home h1")
    assert p.locator("#home").inner_text().splitlines() == ["OpenPath for teachers", "Sign in"]
    assert p.evaluate("getComputedStyle(document.documentElement).colorScheme") == "dark"
    assert p.evaluate("document.documentElement.scrollWidth <= window.innerWidth"), "the home page scrolls sideways"
    shot(p, "teacher-phone-home")
    p.click("#home [data-signin]")
    p.wait_for_selector("#signinForm")
    shot(p, "teacher-phone-signin")
    ctx.close()


def test_overview_drawer_actions_after_kavya_syncs(page, context, server, shot):
    reset(server)
    teacher = context.new_page()
    teacher.set_viewport_size(SIZES["laptop"])
    open_teacher(teacher, server)
    assert "No updates yet" in teacher.inner_text("#feed")

    open_app(page, server)
    kavya_to_plan(page)
    page.check("input[data-act=task][data-id=t1]")
    wait_for_sync(page)

    teacher.wait_for_function("document.getElementById('feed').innerText.includes('chose Lab technician')", timeout=8000)
    teacher.wait_for_function("document.getElementById('feed').innerText.includes('finished a plan step (1/7)')", timeout=8000)
    overview_card = teacher.locator('#v-overview .student-card[data-open="10B-07"]')
    assert "10B-07" in overview_card.inner_text()
    shot(teacher, "teacher-laptop-overview")

    teacher.click("[data-tab=students]")
    teacher.wait_for_selector("tr[data-roll='10B-07']")
    row = teacher.inner_text("tr[data-roll='10B-07']")
    assert "Lab technician" in row and "Plan 1/7" in row and "Needs help" in row and "Bank account" in row and "live" in row
    shot(teacher, "teacher-laptop-students")
    teacher.click("[data-filter=new]")
    assert "No students match" in teacher.inner_text("#studentList")
    teacher.click("[data-filter=needs_help]")
    assert teacher.locator("#studentList tbody tr").count() == 9          # 8 sample students and Kavya
    teacher.click("[data-filter=all]")
    teacher.fill("#search", "kavya")
    assert teacher.locator("#studentList tbody tr").count() == 1

    teacher.click("tr[data-roll='10B-07']")
    teacher.wait_for_selector("#drawer h2")
    d = teacher.inner_text("#drawer")
    for want in ("Kavya S", "DMLT diploma", "Week 1", "1/2", "Next step", "Listen to two more stories", "How you can help",
                 "Bank account (Aadhaar)", "post office", "Message for parents"):
        assert want in d, want
    assert all(text not in d for text in ("Activity from her phone", "What her phone shares", "Never shared", "last update"))
    shot(teacher, "teacher-laptop-drawer")
    teacher.click("#closeDrawer")
    assert teacher.is_hidden("#drawer")

    teacher.click("[data-tab=actions]")
    teacher.wait_for_selector("#act-bank_account_aadhaar")
    act = teacher.inner_text("#act-bank_account_aadhaar")
    assert "4 need a bank account" in act and "Kavya S" in act and "Copy parent message" in act
    action_card = teacher.locator('#act-bank_account_aadhaar .student-card[data-open="10B-07"]')
    assert "10B-07" in action_card.inner_text()
    action_card.click()
    teacher.wait_for_selector("#drawer h2")
    assert teacher.inner_text("#drawer h2") == "Kavya S"
    teacher.click("#closeDrawer")
    shot(teacher, "teacher-laptop-actions")


def test_overview_metric_cards_open_exact_roster_subset_and_clear(page, server):
    reset(server)
    open_teacher(page, server)
    response = page.request.get(server + "/api/class", headers={"X-Teacher-Code": PASSCODE})
    assert response.status == 200
    students = response.json()["students"]
    expected_by_filter = {
        "path": [s["roll"] for s in students if s["path"]],
        "on_track": [s["roll"] for s in students if s["status"] in ("on_track", "done")],
        "needs_help": [s["roll"] for s in students if s["blocker"] in {"bank_account_aadhaar", "income_certificate", "community_certificate", "aadhaar"}],
        "inactive": [s["roll"] for s in students if s["days_since_active"] is not None and s["days_since_active"] >= 7],
    }

    for key, expected in expected_by_filter.items():
        page.click("[data-tab=students]")
        page.fill("#search", "definitely no matching student")
        page.click("[data-tab=overview]")
        card = page.locator(f'.fig[data-metric-filter="{key}"]')
        card.click()
        page.wait_for_selector("#v-students:not([hidden])")
        assert page.input_value("#search") == ""
        assert page.locator(f'#filters [data-filter="{key}"]').get_attribute("aria-pressed") == "true"
        assert page.locator("#filterState").inner_text().startswith("Showing:")
        actual = page.locator("#studentList tbody tr").evaluate_all("rows => rows.map(row => row.dataset.roll)")
        assert actual == sorted(expected)
        page.locator("#filterState [data-clear-filter]").click()
        assert page.locator('#filters [data-filter="all"]').get_attribute("aria-pressed") == "true"
        all_rows = page.locator("#studentList tbody tr").evaluate_all("rows => rows.map(row => row.dataset.roll)")
        assert all_rows == sorted(s["roll"] for s in students)


def test_teacher_language_switches_visible_ui_and_persists(page, server):
    open_teacher(page, server)
    switch = page.locator("#teacherLanguage")
    overview = page.locator("#v-overview")
    assert "This week" in overview.inner_text()
    assert "இந்த வாரம்" not in overview.inner_text()
    switch.click()
    assert page.locator("html").get_attribute("lang") == "ta"
    assert "இந்த வாரம்" in overview.inner_text()
    assert "This week" not in overview.inner_text()
    assert "அரசு மேல்நிலைப் பள்ளி" in page.locator("#school").inner_text()
    page.click("[data-tab=students]")
    assert "மாணவர்" in page.locator("#studentList thead").inner_text()
    assert "10B-01" in page.locator("#studentList tbody").inner_text()
    page.click("[data-tab=ask]")
    assert page.locator("#askLang").input_value() == "ta"
    page.reload()
    page.wait_for_selector("#teacherLanguage")
    assert page.locator("html").get_attribute("lang") == "ta"
    switch.click()
    assert page.locator("html").get_attribute("lang") == "en"


def test_ask(page, server, shot):
    reset(server)
    page.set_viewport_size(SIZES["laptop"])
    open_teacher(page, server, "ask")
    page.wait_for_selector("#suggest button")
    page.click("#suggest button:has-text('Who needs help this week?')")
    page.wait_for_selector(".a .text")
    a = page.inner_text(".a")
    assert "need help with a document" in a and "Anitha R (10B-01)" in a and "Answered from your class data" in a
    page.fill("#askInput", "Explain Pudhumai Penn")
    page.click("#askForm button")
    page.wait_for_function("document.querySelectorAll('.a .text').length === 2")
    second = page.locator(".a").nth(1).inner_text()
    assert "Pudhumai Penn" in second and "Sources" in second and "phone" in second
    page.fill("#askInput", "Write a poem about my class")      # no AI in fake mode: offers what it can answer
    page.click("#askForm button")
    page.wait_for_function("document.querySelectorAll('.a').length === 3 && !document.querySelector('.a:last-child .muted')")
    assert "I can answer these straight away" in page.locator(".a").nth(2).inner_text()
    page.select_option("#askLang", "ta")
    page.click("#suggest button:has-text('இந்த வாரம் யாருக்கு உதவி தேவை?')")
    page.wait_for_function("document.querySelectorAll('.a .text').length === 4")
    assert "ஆவண உதவி தேவை" in page.locator(".a .text").nth(3).inner_text()
    shot(page, "teacher-laptop-ask")


def test_phone_shares_only_student_progress(page, server):
    reset(server)
    updates = []
    page.on("request", lambda req: updates.extend(req.post_data_json["events"]) if req.url.endswith("/api/sync") else None)
    open_app(page, server)
    kavya_to_plan(page)
    wait_for_sync(page)
    assert {key: value for key, value in updates[-1].items() if key not in {"event_id", "ts"}} == {
        "student": "10B-07",
        "step": "plan",
        "path": "labtech",
        "plan_done": "0/7",
        "weeks": ["0/2", "0/3", "0/1", "0/1"],
        "next_task": "lesson",
        "blocker": "bank_account_aadhaar",
    }


def test_teacher_screens_at_phone_size(browser, server, shot):
    ctx = browser.new_context(viewport=SIZES["phone"], device_scale_factor=1)
    p = ctx.new_page()
    open_teacher(p, server)
    shot(p, "teacher-phone-overview")
    tabs = p.locator('[data-tab]')
    assert tabs.count() == 4
    assert all(tabs.nth(i).bounding_box()["x"] + tabs.nth(i).bounding_box()["width"] <= SIZES["phone"]["width"] for i in range(4))
    p.focus("[data-tab=overview]")
    p.keyboard.press("ArrowRight")
    assert p.locator("[data-tab=students]").get_attribute("aria-selected") == "true"
    p.wait_for_selector("#studentList tbody tr")
    shot(p, "teacher-phone-students")
    p.click("tr[data-roll='10B-01']")
    p.wait_for_selector("#drawer h2")
    shot(p, "teacher-phone-drawer")
    ctx.close()


def test_drawer_can_retry_and_return_focus(page, server):
    open_teacher(page, server, "students")
    route = "**/api/student/10B-01"
    page.route(route, lambda request: request.abort(), times=1)
    student = page.locator('#studentList [data-open="10B-01"]')
    student.focus()
    page.keyboard.press("Enter")
    page.wait_for_selector("#retryDrawer")
    assert page.locator("#closeDrawer").evaluate("el => el === document.activeElement")
    page.keyboard.press("Shift+Tab")
    assert page.locator("#retryDrawer").evaluate("el => el === document.activeElement")
    page.keyboard.press("Enter")
    page.wait_for_selector("#drawer h2")
    page.keyboard.press("Escape")
    assert page.is_hidden("#drawer")
    assert student.evaluate("el => el === document.activeElement")
