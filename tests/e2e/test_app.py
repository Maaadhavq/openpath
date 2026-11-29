"""Browser tests for the student app, run against the server in fake mode."""
from __future__ import annotations

from helpers import kavya_to_plan, open_app, open_demo_family, unlock_kavya


def test_desktop_gate_offers_student_and_teacher(page, server):
    page.set_viewport_size({"width": 1280, "height": 800})
    page.goto(server + "/")
    page.wait_for_selector("[data-act=role-student]")
    assert page.locator("[data-act=role-teacher]").is_visible()
    page.click("[data-act=role-student]")
    assert page.locator("#roleGate").is_hidden()
    page.wait_for_selector("[data-act=settings]")


def test_desktop_gate_teacher_opens_the_dashboard(page, server):
    page.set_viewport_size({"width": 1280, "height": 800})
    page.goto(server + "/")
    page.wait_for_selector("[data-act=role-teacher]")
    page.click("[data-act=role-teacher]")
    page.wait_for_url("**/teacher/")


def test_checks_pass(page, server):
    open_app(page, server)
    c = page.evaluate("window.OPENPATH_CHECKS")
    assert c["passed"] == c["total"] == 47
    assert c["genderSwapChanged"] == 0 and c["genderSwapN"] == 1000
    assert c["networkCallsInFlow"] == 0
    assert c["schemes"] == 11 and c["paths"] == 14 and c["ruleChecks"] == 26


def test_plan_story_uses_device_voice(page, server):
    """The plan's story button falls back to the device TTS when no clip is shipped."""
    open_app(page, server)
    kavya_to_plan(page)
    page.evaluate("""() => { window.__spoken = []; speechSynthesis.speak = u => window.__spoken.push(u.text); }""")
    page.click('[data-act=plan-story]')
    page.wait_for_function('window.__spoken.length === 1')
    assert 'DMLT' in page.evaluate('window.__spoken[0]')


def test_round2_demo_path(page, server, shot):
    """Kavya's Round 2 path still gives the same paths, plan and scheme results."""
    open_app(page, server)
    unlock_kavya(page)
    page.click("[data-act=sample-answers]")
    page.click("[data-act=go][data-s=details]")
    page.click("[data-act=sample-profile]")
    page.click("[data-act=go][data-s=skills]")
    page.click("[data-act=go][data-s=paths]")
    ids = page.eval_on_selector_all("article[data-path]", "els => els.map(e => e.dataset.path)")
    assert ids == ["nursing", "labtech", "accounts", "agri"]
    page.click("[data-act=choose][data-id=labtech]")
    page.wait_for_selector("#planDone")
    assert page.inner_text("#planDone").startswith("0/7")
    page.click("[data-act=go][data-s=support]")
    pud = page.locator("article[data-scheme=pudhumai]")
    assert pud.get_attribute("data-status") == "later"
    assert "Bank account linked to Aadhaar" in pud.inner_text()
    assert page.get_attribute("article[data-scheme=yasasvi_pre]", "data-status") == "likely"
    page.click("[data-act=ready][data-id=yasasvi_pre]")
    page.wait_for_selector(".sheet")
    shot(page, "laptop-support-sheet")
    page.click(".sheet [data-act=close-sheet]")
    page.click("[data-act=panel][data-id=checks]")
    assert page.inner_text("#ckRules") == "47/47"


def test_progress_survives_reload(page, server):
    open_app(page, server)
    kavya_to_plan(page)
    page.check("input[data-act=task][data-id=t1]")
    page.reload()
    page.wait_for_function("window.OPENPATH && window.OPENPATH_CHECKS")
    unlock_kavya_any(page)
    page.wait_for_selector("#planDone")
    assert page.inner_text("#planDone").startswith("1/7")


def unlock_kavya_any(page):
    open_demo_family(page)
    page.click("[data-act=who][data-id=kavya]")
    for pin in ("sun", "leaf", "star"):
        page.click(f"[data-act=pin][data-id={pin}]")


def test_installable_and_offline(page, context, server, shot):
    """The service worker installs; with the network off, a reload still works and the rules still run."""
    open_app(page, server)
    m = page.evaluate("fetch('/manifest.webmanifest').then(r => r.json())")
    assert m["display"] == "standalone" and m["start_url"] == "/" and m["theme_color"] == "#faf9f6"
    assert {i["sizes"] for i in m["icons"]} == {"192x192", "512x512"} and any(i.get("purpose") == "maskable" for i in m["icons"])
    page.evaluate("navigator.serviceWorker.ready")
    page.wait_for_function("navigator.serviceWorker.controller !== null")
    cached = page.evaluate("caches.keys().then(k => Promise.all(k.map(n => caches.open(n).then(c => c.keys()).then(r => r.map(x => new URL(x.url).pathname))))).then(a => a.flat())")
    for must in ("/index.html", "/js/engine.js", "/data/paths.json", "/icons/icon-192.png"):
        assert must in cached

    context.set_offline(True)
    page.reload()
    page.wait_for_function("window.OPENPATH && window.OPENPATH_CHECKS")
    c = page.evaluate("window.OPENPATH_CHECKS")
    assert c["passed"] == 47 and c["networkCallsInFlow"] == 0
    assert "Offline" not in page.inner_text("#phTop")
    assert page.evaluate("!navigator.onLine")
    page.wait_for_function("window.OPENPATH_CHECKS.appKB > 0")       # app size = what the service worker stores
    kavya_to_plan(page)
    page.click("[data-act=go][data-s=support]")
    pud = page.locator("article[data-scheme=pudhumai]")
    assert pud.get_attribute("data-status") == "later"
    assert "Bank account linked to Aadhaar" in pud.inner_text()
    shot(page, "laptop-offline-support")
    context.set_offline(False)
