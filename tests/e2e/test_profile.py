"""The active student's avatar stays on this device and follows the unlocked profile."""
from __future__ import annotations

import base64

from playwright.sync_api import expect

from helpers import open_app, open_demo_family, unlock_kavya


def test_profile_photo_stays_local_and_scoped_to_the_unlocked_student(browser, server):
    context = browser.new_context(viewport={"width": 320, "height": 800})
    page = context.new_page()
    outgoing = []
    page.on("request", lambda request: outgoing.append(request.post_data or ""))
    open_app(page, server)
    page.evaluate("""() => localStorage.setItem('op.students', JSON.stringify([{
        roll: '10B-29', name: 'ChandrakalaVijayalakshmi', pin: ['sun', 'leaf', 'star'], family: '9840012345'
    }]))""")
    page.evaluate("""() => localStorage.setItem('op.families', JSON.stringify([{ phone: '9840012345' }]))""")
    open_demo_family(page)
    unlock_kavya(page)

    nav = page.locator("#phNav")
    expect(nav.get_by_role("button")).to_have_count(5)
    nav.get_by_role("button", name="Kavya, profile").click()
    expect(page.get_by_role("heading", name="Kavya", exact=True)).to_be_visible()
    expect(page.locator("#phBody .profile-avatar")).to_have_text("K")
    photo_input = page.locator("#profilePhoto")
    photo_input.set_input_files({"name": "bad.jpg", "mimeType": "image/jpeg", "buffer": b"invalid photo"})
    expect(page.locator("#profilePhotoStatus")).to_contain_text("Could not open")

    image_data = page.evaluate("""() => {
        const canvas = document.createElement('canvas');
        canvas.width = 640;
        canvas.height = 480;
        return canvas.toDataURL('image/png').split(',')[1];
    }""")
    file = {"name": "photo.png", "mimeType": "image/png", "buffer": base64.b64decode(image_data)}

    context.set_offline(True)
    page.evaluate("""() => {
        const decode = window.createImageBitmap;
        window.restorePhotoDecode = () => { window.createImageBitmap = decode; };
        window.createImageBitmap = async (file) => {
            const bitmap = await decode.call(window, file);
            return new Promise(resolve => { window.finishPhotoDecode = () => resolve(bitmap); });
        };
    }""")
    photo_input.set_input_files(file)
    page.wait_for_function("!!window.finishPhotoDecode", timeout=5000)
    page.click("[data-act=lock]")
    unlock_kavya(page)
    page.evaluate("window.finishPhotoDecode()")
    page.wait_for_function("!document.querySelector('#phNav .profile-avatar img')")
    assert page.evaluate("Object.keys(localStorage).every(k => !k.startsWith('op.photo.'))")
    page.evaluate("window.restorePhotoDecode()")

    nav.get_by_role("button", name="Kavya, profile").click()
    photo_input.set_input_files(file)
    expect(page.locator("#profilePhotoStatus")).to_have_text("Photo saved.")
    avatar = nav.locator(".profile-avatar img")
    page.wait_for_function("document.querySelector('#phNav .profile-avatar img').naturalWidth === 192")
    stored = avatar.get_attribute("src")
    assert stored.startswith("data:image/jpeg;base64,")
    page.click("[data-act=lock]")
    expect(nav).to_be_hidden()
    page.click("[data-act=fam-switch]")
    page.fill("#famPhone", "9840012345")
    page.click("[data-act=fam-open]")
    page.click("[data-act=who][data-id='10B-29']")
    for icon in ("sun", "leaf", "star"):
        page.click(f"[data-act=pin][data-id={icon}]")
    long_tab = nav.get_by_role("button", name="ChandrakalaVijayalakshmi, profile")
    expect(long_tab.locator(".profile-avatar")).to_have_text("C")
    for width in (320, 393, 1280):
        page.set_viewport_size({"width": width, "height": 800})
        assert nav.evaluate("(nav) => nav.scrollWidth <= nav.clientWidth")
    long_tab.click()
    expect(page.get_by_role("heading", name="ChandrakalaVijayalakshmi", exact=True)).to_be_visible()
    photo_input.set_input_files(file)
    expect(page.locator("#profilePhotoStatus")).to_have_text("Photo saved.")
    assert page.evaluate("""() => Object.keys(localStorage).filter(k => k.startsWith('op.photo.')).length""") == 2

    page.click("[data-act=lock]")
    page.click("[data-act=fam-switch]")
    open_demo_family(page)
    unlock_kavya(page)
    expect(avatar).to_have_attribute("src", stored)
    nav.get_by_role("button", name="Kavya, profile").click()
    page.get_by_role("button", name="Remove photo").click()
    expect(nav.locator(".profile-avatar")).to_have_text("K")
    assert page.evaluate("""() => Object.keys(localStorage).filter(k => k.startsWith('op.photo.')).length""") == 1
    context.set_offline(False)
    assert not any("data:image" in body or "photoId" in body for body in outgoing)
    context.close()
