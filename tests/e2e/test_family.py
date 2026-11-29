"""Student sign-in: welcome page -> family by phone number -> that family's students -> picture PIN.
School and family details are filled in while adding a student. Demo family numbers stay local; the Ranjan
account sends its phone only for server sign-in and stores the returned family token on the device."""
from __future__ import annotations

from helpers import open_app

PHONE = {"width": 390, "height": 844}


def test_family_by_phone_number(browser, server, shot):
    ctx = browser.new_context(viewport=PHONE, device_scale_factor=1)
    page = ctx.new_page()
    bodies = []
    page.on("request", lambda r: bodies.append(r.post_data or "") if r.method == "POST" else None)
    open_app(page, server)
    page.wait_for_selector("#famPhone")
    assert page.locator("[data-act=fam-demo]").count() == 1
    shot(page, "phone-0-welcome")

    page.fill("#famPhone", "12345")
    page.click("[data-act=fam-open]")
    assert "10-digit" in page.inner_text("#phBody")
    page.fill("#famPhone", "98400 12345")
    page.click("[data-act=fam-open]")
    assert "No family with this number" in page.inner_text("#phBody")
    page.click("text=New family with this number")
    assert page.input_value("#famPhone").replace(" ", "") == "9840012345"
    page.fill("#famName", "Selvam")
    page.click("[data-act=fam-create]")
    page.wait_for_selector("text=The Selvam family")
    body = page.inner_text("#phBody")
    assert "2345" in body and "9840012345" not in body and "Kavya" not in body     # masked number; not the demo family

    # add a student: roll and name, then school and family details, then her picture PIN
    page.click("[data-act=who][data-id=new]")
    page.fill("#regRoll", "27")
    page.fill("#regName", "Divya")
    page.click("[data-act=reg-next]")
    page.wait_for_selector("text=School and family details")
    page.click("[data-act=set][data-k=cls][data-v='10']")
    page.click("[data-act=set][data-k=school][data-v='\"govt\"']")
    shot(page, "phone-0-add-student-details")
    page.click("[data-act=reg-details]")
    for pin in ("fish", "moon", "sun"):
        page.click(f"[data-act=pin][data-id={pin}]")
    page.wait_for_selector("[data-act=ans]")
    page.click("[data-act=ans][data-q=home][data-o=repair]")
    page.click("[data-act=ans][data-q=school][data-o=computer]")
    page.click("[data-act=ans][data-q=style][data-o=hands]")
    page.click("[data-act=go][data-s=skills]")                 # straight to skills: details were filled when she was added
    page.wait_for_selector("[data-act=go][data-s=paths]")

    page.click("[data-act=lock]")
    page.wait_for_selector("[data-act=who][data-id='10B-27']")
    page.reload()                                              # the family stays open on this phone
    page.wait_for_selector("[data-act=who][data-id='10B-27']")
    page.click("[data-act=fam-switch]")
    page.wait_for_selector("#famPhone")
    page.fill("#famPhone", "+91 98400 12345")
    page.click("[data-act=fam-open]")
    page.wait_for_selector("[data-act=who][data-id='10B-27']")

    page.click("[data-act=fam-switch]")
    page.click("[data-act=fam-demo]")
    page.wait_for_selector("[data-act=who][data-id=kavya]")
    assert page.locator("[data-act=who][data-id='10B-27']").count() == 0   # Divya belongs to the Selvam family

    page.wait_for_timeout(500)
    assert bodies and not any("9840012345" in b or "Selvam" in b for b in bodies), "the family number or name left the phone"
    ctx.close()


def test_ranjan_family_accepts_its_server_account(browser, server):
    ctx = browser.new_context(viewport=PHONE, device_scale_factor=1)
    page = ctx.new_page()
    open_app(page, server)
    page.fill("#famPhone", "1234567890")
    page.click("[data-act=fam-open]")
    page.wait_for_selector("text=Ranjan")
    body = page.inner_text("#phBody")
    assert "10-digit" not in body and "10 இலக்க" not in body
    page.wait_for_function("""() => {
        const families = JSON.parse(localStorage.getItem('op.families') || '[]');
        return families.some(f => f.phone === '1234567890' && f.serverId && f.token);
    }""")
    ctx.close()
