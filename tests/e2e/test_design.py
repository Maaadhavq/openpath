"""The design's promises (docs/DESIGN.md), checked in a real browser:

- every text colour meets WCAG AA (4.5:1) on each surface it is drawn on, and the plan dots meet 3:1, in light and
  dark, on both the student app and the teacher page. The colours are read from the page's own CSS variables;
- the self-hosted fonts load, also with the network off (no font CDN, CLAUDE.md section 2.5);
- no screen scrolls sideways at phone width.
"""
from __future__ import annotations

import pytest

from helpers import kavya_to_plan, open_app, open_teacher

# Status words are plain coloured text (no pill behind them), so each text colour must work on every surface it meets.
# Table rows add two: the live row (mayil-tint) and its brief flash when an update arrives (mambazham-tint).
SURFACES = ["sunnambu", "maavu", "tint", "mayil-tint", "mambazham-tint"]
TEXT = {
    "mai": SURFACES + ["arakku-tint", "ilai-tint"],
    "muted": SURFACES,
    "mayil": SURFACES,
    "arakku": SURFACES + ["arakku-tint"],
    "mambazham-ink": SURFACES,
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
    pairs = [[fg, bg] for fg, bgs in TEXT.items() for bg in bgs]
    res = page.evaluate(CONTRAST_JS, pairs)
    ctx.close()
    assert (res["pageLum"] < 0.05) == (scheme == "dark"), f"the {scheme} tokens did not apply"
    low = [f"{fg} on {bg}: {r:.2f}" for fg, bg, r in res["pairs"] if r < 4.5]
    assert not low, f"{scheme} {where}: below WCAG AA: " + "; ".join(low)


FONTS_JS = """async () => {
  const want = [['700 22px "Anek Tamil"', 'உன் திட்டம் Plan'], ['400 16px "Mukta Malar"', 'வாரம் Week'], ['600 16px "Mukta Malar"', 'பேசு Speak']];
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
    assert len(fonts) == 6, f"the service worker should precache the six font files, has {fonts}"

    context.set_offline(True)
    page.reload()
    page.wait_for_function("window.OPENPATH && window.OPENPATH_CHECKS")
    loaded = page.evaluate(FONTS_JS)
    for font, faces in loaded.items():
        # Each request needs both subsets (Tamil and Latin text), so two faces, both loaded from the cache.
        assert faces and all(s == "loaded" for s in faces), f"{font} offline: {faces}"
    family = page.evaluate("getComputedStyle(document.querySelector('.h') || document.body).fontFamily")
    assert "Anek Tamil" in family
    context.set_offline(False)


SIDEWAYS = "document.documentElement.scrollWidth <= window.innerWidth"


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
