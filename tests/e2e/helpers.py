"""Shared helpers for the browser tests."""
from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PASSCODE = "246810"
TEACHER = {"X-Teacher-Code": PASSCODE}     # the teacher code falls back to the demo passcode
SHOTS = ROOT / "test-results"
FAKE_WAV = Path(__file__).resolve().parent / "kavya_home.wav"


def wait_for_sync(page, **options):
    """Wait for an acknowledged sync and for every queued snapshot to drain."""
    page.wait_for_function(
        "localStorage.getItem('op.syncedAt') !== null && JSON.parse(localStorage.getItem('op.queue') || '[]').length === 0",
        **options,
    )


def open_app(page, base: str, language: str | None = 'en'):
    page.goto(base + "/")
    page.wait_for_function("window.OPENPATH && window.OPENPATH_CHECKS")
    if page.locator("[data-act=role-student]").count() and page.locator("[data-act=role-student]").is_visible():
        page.click("[data-act=role-student]")
    if language and page.locator("html").get_attribute("lang") != language:
        page.evaluate("language => localStorage.setItem('op.lang', JSON.stringify(language))", language)
        page.reload()
        page.wait_for_function("window.OPENPATH && window.OPENPATH_CHECKS")
        if page.locator("[data-act=role-student]").count() and page.locator("[data-act=role-student]").is_visible():
            page.click("[data-act=role-student]")
    page.evaluate("window.OPENPATH.ready")
    if language and page.locator("html").get_attribute("lang") != language:
        page.wait_for_function("(language) => document.documentElement.lang === language", arg=language)


def open_demo_family(page):
    """From the welcome page, open the demo family (Kavya and Anbu). Does nothing if a family is already open."""
    if page.locator("[data-act=fam-demo]").count():
        page.click("[data-act=fam-demo]")
    page.wait_for_selector("[data-act=who][data-id=kavya]")


def unlock_kavya(page):
    open_demo_family(page)
    page.click("[data-act=who][data-id=kavya]")
    for pin in ("sun", "leaf", "star"):
        page.click(f"[data-act=pin][data-id={pin}]")
    page.wait_for_selector("[data-act=ans]")


def kavya_to_plan(page, path_id: str = "labtech"):
    """Kavya's demo path by taps: sample answers, sample details, skills, paths, choose a path."""
    unlock_kavya(page)
    page.click("[data-act=sample-answers]")
    page.click("[data-act=go][data-s=details]")
    page.click("[data-act=sample-profile]")
    page.click("[data-act=go][data-s=skills]")
    page.click("[data-act=go][data-s=paths]")
    page.click(f"[data-act=choose][data-id={path_id}]")
    page.wait_for_selector("#planDone")


def open_teacher(page, base: str, tab: str | None = None):
    """Signs in to the teacher page with the class code and opens a tab."""
    page.add_init_script(f"localStorage.setItem('op.teacher.code', '{PASSCODE}')")
    page.goto(base + "/teacher/")
    page.wait_for_selector("#v-overview .figs")
    if tab:
        page.click(f"[data-tab={tab}]")
        if tab == "students":
            page.wait_for_selector("#studentList tbody tr")
