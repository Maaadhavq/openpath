"""The design's promises (docs/DESIGN.md), checked in a real browser:

- every text colour meets WCAG AA (4.5:1) on each surface it is drawn on, and the plan dots meet 3:1, in light and
  dark, on both the student app and the teacher page. The colours are read from the page's own CSS variables;
- the self-hosted fonts load, also with the network off (no font CDN, CLAUDE.md section 2.5);
- no screen scrolls sideways at phone width.
"""
from __future__ import annotations

import pytest

from helpers import kavya_to_plan, open_app, open_teacher, unlock_kavya

# Status words are plain coloured text (no pill behind them), so each text colour must work on every surface it meets.
# Table rows add two: the live row (mayil-tint) and its brief flash when an update arrives (mambazham-tint).
SURFACES = ["sunnambu", "maavu", "tint", "mayil-tint", "mambazham-tint"]
TEXT = {
    "mai": SURFACES + ["arakku-tint", "ilai-tint"],
    "muted": SURFACES,
    "mayil": SURFACES,
    "arakku": SURFACES + ["arakku-tint"],
    "mambazham-ink": SURFACES,
    "on-mambazham": ["mambazham"],
    "ilai": SURFACES + ["ilai-tint"],
    "no": SURFACES,
    "on-mayil": ["mayil"],
    "on-band": ["band", "band-btn"],              # the phone's header band
    "band-muted": ["band"],
    "band-alert": ["band"],
}
# The pulli dots are mayil too. Graphics need only 3:1, and mayil already meets 4.5:1 as text on every surface the dots use.

# Resolves each token through a real element, so any colour syntax works, then computes the WCAG ratio.
CONTRAST_JS = """(pairs) => {
  const probe = document.createElement('span');
  document.body.appendChild(probe);
  const rgb = name => {
    probe.style.color = 'var(--' + name + ')';
    const m = getComputedStyle(probe).color.match(/[\\d.]+/g).map(Number);
    return m.slice(0, 3);
  };
  const lum = c => {
    const [r, g, b] = c.map(v => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); });
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const out = pairs.map(([fg, bg]) => {
    const a = lum(rgb(fg)), b = lum(rgb(bg));
    return [fg, bg, (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05)];
  });
  const page = lum(rgb('sunnambu'));
  probe.remove();
  return {pairs: out, pageLum: page};
}"""


@pytest.mark.parametrize("scheme", ["light", "dark"])
@pytest.mark.parametrize("where", ["/", "/teacher/"])
def test_token_contrast(browser, server, scheme, where):
    ctx = browser.new_context(color_scheme=scheme)
    page = ctx.new_page()
    page.goto(server + where)
    page.wait_for_load_state("load")
    assert page.locator("body").evaluate("(body) => getComputedStyle(body).fontFamily").startswith("Geist")
    pairs = [[fg, bg] for fg, bgs in TEXT.items() for bg in bgs]
    res = page.evaluate(CONTRAST_JS, pairs)
    ctx.close()
    assert (res["pageLum"] < 0.05) == (scheme == "dark"), f"the {scheme} tokens did not apply"
    low = [f"{fg} on {bg}: {r:.2f}" for fg, bg, r in res["pairs"] if r < 4.5]
    assert not low, f"{scheme} {where}: below WCAG AA: " + "; ".join(low)


FONTS_JS = """async () => {
  const want = [['400 16px Geist', 'Career paths'], ['650 24px Geist', 'Plan'], ['700 22px "Anek Tamil"', 'உன் திட்டம் Plan'], ['400 16px "Mukta Malar"', 'வாரம் Week'], ['600 16px "Mukta Malar"', 'பேசு Speak']];
  const out = {};
  for (const [font, text] of want) {
    try { out[font] = (await document.fonts.load(font, text)).map(f => f.status); }
    catch (e) { out[font] = ['error: ' + e.name]; }
  }
  return out;
}"""


def test_fonts_load_offline(page, context, server):
    open_app(page, server)
    page.evaluate("navigator.serviceWorker.ready")
    page.wait_for_function("navigator.serviceWorker.controller !== null")
    cached = page.evaluate("caches.keys().then(k => Promise.all(k.map(n => caches.open(n).then(c => c.keys()).then(r => r.map(x => new URL(x.url).pathname))))).then(a => a.flat())")
    fonts = [p for p in cached if p.startswith("/fonts/")]
    assert set(fonts) == {
        "/fonts/Geist-latin.woff2", "/fonts/AnekTamil-700-tamil.woff2",
        "/fonts/MuktaMalar-400-tamil.woff2", "/fonts/MuktaMalar-600-tamil.woff2",
    }
    assert "/theme.css" in cached

    context.set_offline(True)
    page.reload()
    page.wait_for_function("window.OPENPATH && window.OPENPATH_CHECKS")
    loaded = page.evaluate(FONTS_JS)
    for font, faces in loaded.items():
        assert faces and all(s == "loaded" for s in faces), f"{font} offline: {faces}"
    family = page.evaluate("getComputedStyle(document.querySelector('.h') || document.body).fontFamily")
    assert family.startswith("Geist") and "Anek Tamil" in family
    context.set_offline(False)


SIDEWAYS = "document.documentElement.scrollWidth <= window.innerWidth"


def test_appearance_is_shared_and_loads_offline(browser, server):
    with browser.new_context(viewport={"width": 390, "height": 844}, color_scheme="dark") as context:
        student = context.new_page()
        open_app(student, server)
        teacher = context.new_page()
        open_teacher(teacher, server)
        teacher_theme = teacher.locator("#teacherTheme")
        assert teacher_theme.get_attribute("aria-checked") == "true"

        student.click("[data-act=settings]")
        dialog = student.get_by_role("dialog", name="Settings")
        student_theme = dialog.get_by_role("switch", name="Dark mode")
        assert dialog.get_by_text("What your teacher sees").count() == 0
        assert dialog.locator("#settingsSync").count() == 0
        student_theme.press("Space")
        assert student_theme.get_attribute("aria-checked") == "false"
        assert student_theme.evaluate("element => element === document.activeElement")
        assert student.locator("html").evaluate("el => getComputedStyle(el).colorScheme") == "light"
        teacher.wait_for_function("document.documentElement.dataset.theme === 'light'")
        assert teacher_theme.get_attribute("aria-checked") == "false"

        teacher_theme.click()
        student.wait_for_function("document.documentElement.dataset.theme === 'dark'")
        assert student_theme.get_attribute("aria-checked") == "true"
        assert student.locator("#themeOverride").get_attribute("content") == "#0b2024"
        assert teacher.locator("#themeOverride").get_attribute("content") == "#0c1011"
        student.evaluate("navigator.serviceWorker.ready")
        student.wait_for_function("navigator.serviceWorker.controller !== null")
        context.set_offline(True)
        student.reload()
        student.click("[data-act=settings]")
        assert student.get_by_role("switch", name="Dark mode").get_attribute("aria-checked") == "true"
        assert student.locator("html").get_attribute("data-theme") == "dark"


def test_iphone_app_fills_viewport_and_family_controls_are_readable(browser, playwright, server):
    viewport = {"width": 393, "height": 852}
    device = {**playwright.devices["iPhone 15 Pro"], "viewport": viewport}
    with browser.new_context(**device, color_scheme="dark") as context:
        page = context.new_page()
        open_app(page, server)
        page.click("[data-act=fam-demo]")

        switch = page.get_by_role("button", name="Switch family")
        profiles = page.locator(".who")
        assert switch.bounding_box()["height"] >= 52
        assert switch.bounding_box()["width"] == pytest.approx(profiles.bounding_box()["width"], abs=1)
        assert page.locator(".family-prompt").evaluate("node => parseFloat(getComputedStyle(node).fontSize)") >= 17

        unlock_kavya(page)
        for selector in ("#phone", "#phTop", "#phNav"):
            bounds = page.locator(selector).bounding_box()
            assert bounds["x"] == pytest.approx(0, abs=1)
            assert bounds["width"] == pytest.approx(viewport["width"], abs=1)
        bottom_nav = page.locator("#phNav").bounding_box()
        assert bottom_nav["y"] + bottom_nav["height"] == pytest.approx(viewport["height"], abs=1)


def test_no_sideways_scroll_at_phone_width(browser, server):
    ctx = browser.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=1)
    page = ctx.new_page()
    open_app(page, server)
    wide = []
    if not page.evaluate(SIDEWAYS):
        wide.append("lock")
    kavya_to_plan(page)
    if not page.evaluate(SIDEWAYS):
        wide.append("plan")
    for screen in ("discover", "details", "skills", "paths", "support"):
        page.click(f"[data-act=go][data-s={screen}]")
        page.wait_for_timeout(50)
        if not page.evaluate(SIDEWAYS):
            wide.append(screen)
    teacher = ctx.new_page()
    open_teacher(teacher, server)
    for tab in ("overview", "students", "actions", "ask"):
        teacher.click(f"[data-tab={tab}]")
        teacher.wait_for_timeout(100)
        if not teacher.evaluate(SIDEWAYS):
            wide.append("teacher " + tab)
    ctx.close()
    assert not wide, "scrolls sideways at 390 px: " + ", ".join(wide)



@pytest.mark.parametrize("width,motion", [(390, "reduce"), (1280, "no-preference")])
def test_student_navigation_and_settings_focus(browser, server, width, motion):
    with browser.new_context(viewport={"width": width, "height": 844}, reduced_motion=motion) as context:
        page = context.new_page()
        open_app(page, server)
        unlock_kavya(page)
        nav = page.locator("#phNav")
        assert nav.get_by_role("button").count() == 5
        assert nav.locator('[aria-current="page"]').get_attribute("data-s") == "discover"
        for button in nav.get_by_role("button").all():
            assert button.bounding_box()["height"] >= 44

        settings = page.locator('[data-act="settings"]')
        settings.focus()
        page.keyboard.press("Enter")
        dialog = page.get_by_role("dialog", name="Settings")
        assert dialog.evaluate("(dialog) => dialog === document.activeElement")
        assert page.locator("#phBody").evaluate("(body) => body.inert")
        animation = "none" if motion == "reduce" else "sheet-in"
        assert dialog.evaluate("(dialog) => getComputedStyle(dialog).animationName") == animation

        page.keyboard.press("Shift+Tab")
        assert dialog.locator("button").last.evaluate("(button) => button === document.activeElement")
        page.keyboard.press("Tab")
        assert dialog.locator("button").first.evaluate("(button) => button === document.activeElement")

        dialog.locator("#passcode").fill("123")
        dialog.locator("#passcode").focus()
        page.evaluate("window.dispatchEvent(new Event('online'))")
        assert dialog.locator("#passcode").input_value() == "123"
        assert dialog.locator("#passcode").evaluate("(input) => input === document.activeElement")

        page.keyboard.press("Escape")
        assert not dialog.is_visible()
        assert settings.evaluate("(button) => button === document.activeElement")
        assert not page.locator("#phBody").evaluate("(body) => body.inert")



@pytest.mark.parametrize("legacy", [None, "bi", "both"])
def test_student_language_has_one_translation(page, server, legacy):
    if legacy:
        page.add_init_script(
            "if (!localStorage.getItem('op.lang')) localStorage.setItem('op.lang', JSON.stringify(" + repr(legacy) + "))"
        )
    open_app(page, server, language=None)
    assert page.locator("html").get_attribute("lang") == "ta"
    if legacy:
        assert page.evaluate("JSON.parse(localStorage.getItem('op.lang'))") == "ta"
    assert "குடும்ப போன் எண்" in page.locator("#phBody").inner_text()
    assert "Family phone number" not in page.locator("#phBody").inner_text()

    unlock_kavya(page)
    nav = page.locator("#phNav")
    assert nav.locator("[data-s] > span:last-child").all_text_contents() == ["கண்டறி", "பாதைகள்", "திட்டம்", "உதவி", "காவ்யா"]
    assert "Question 1" not in page.locator("#phBody").inner_text()

    page.locator("[data-act=settings]").click()
    dialog = page.get_by_role("dialog", name="அமைப்புகள்")
    assert dialog.locator("[data-act=setlang]").count() == 2
    assert dialog.locator("[data-act=setlang][data-v=ta]").get_attribute("aria-pressed") == "true"
    dialog.locator("[data-act=setlang][data-v=en]").click()
    assert page.locator("html").get_attribute("lang") == "en"
    assert nav.locator("[data-s] > span:last-child").all_text_contents() == ["Discover", "Paths", "Plan", "Support", "Kavya"]
    page.reload()
    page.wait_for_function("document.documentElement.lang === 'en'")
    assert page.evaluate("JSON.parse(localStorage.getItem('op.lang'))") == "en"



@pytest.mark.parametrize("language", ["ta", "en"])
def test_upcoming_dates_agenda_at_narrow_width(browser, server, language):
    with browser.new_context(viewport={"width": 320, "height": 740}) as context:
        page = context.new_page()
        open_app(page, server, language=language)
        kavya_to_plan(page)
        agenda = page.locator(".agenda")
        rows = agenda.get_by_role("listitem")
        assert rows.count() == 2
        if language == "ta":
            assert "மார்ச்–ஏப்ரல்" in rows.first.inner_text()
            assert "எதிர்பார்ப்பு" in rows.first.inner_text()
            assert "வழக்கமாக" in rows.last.inner_text()
            assert "Class 10" not in agenda.inner_text()
        else:
            assert "Mar–Apr" in rows.first.inner_text()
            assert "Expected" in rows.first.inner_text()
            assert "Usually" in rows.last.inner_text()
            assert "After Class 10 results" in rows.last.inner_text()
        assert "2027" in rows.first.inner_text()
        assert "2027" not in rows.last.inner_text()
        assert page.evaluate(SIDEWAYS)
