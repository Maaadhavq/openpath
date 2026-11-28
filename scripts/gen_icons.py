"""Draws the app icons with Pillow: a pulli kolam in rice-flour white on peacock blue.

    python scripts/gen_icons.py      -> app/icons/icon-192.png, icon-512.png, maskable-512.png

The mark is the empty-state kolam from app/js/ui.js: eight dots on a 3x3 grid and one unbroken line that loops
around four of them. The loops are a little wider here so the dots stay clear of the line at home-screen size.
docs/DESIGN.md has the colours and the rules for the dots.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

MAYIL = (14, 94, 111, 255)      # --mayil #0e5e6f, peacock's neck
MAAVU = (255, 255, 255, 255)    # --maavu #ffffff, kolam rice flour
OUT = Path(__file__).resolve().parent.parent / "app" / "icons"

# On a 60-unit grid. The line leaves the centre, loops around the top dot, crosses the centre into the left loop,
# then the bottom and the right, and closes where it started: one line, no ends, as a sikku kolam is drawn.
A, B = 19, 41                   # control points; ui.js uses 22 and 38
LOOPS = [
    ((30, 30), (A, A), (A, 3), (30, 3)), ((30, 3), (B, 3), (B, A), (30, 30)),        # around the top dot (30, 12)
    ((30, 30), (A, B), (3, B), (3, 30)), ((3, 30), (3, A), (A, A), (30, 30)),        # around the left dot (12, 30)
    ((30, 30), (B, B), (B, 57), (30, 57)), ((30, 57), (A, 57), (A, B), (30, 30)),    # around the bottom dot (30, 48)
    ((30, 30), (B, A), (57, A), (57, 30)), ((57, 30), (57, B), (B, B), (30, 30)),    # around the right dot (48, 30)
]
DOTS = [(12, 12), (30, 12), (48, 12), (12, 30), (48, 30), (12, 48), (30, 48), (48, 48)]
STROKE, DOT_R = 3.4, 3.6        # in grid units


def bezier(p0, p1, p2, p3, n: int = 64) -> list[tuple[float, float]]:
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append(tuple(u ** 3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3)))
    return pts


def draw(size: int, maskable: bool) -> Image.Image:
    scale = 4                                   # draw large, then downsample for smooth edges
    s = size * scale
    img = Image.new("RGBA", (s, s), MAYIL if maskable else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if not maskable:
        d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.22), fill=MAYIL)
    # Maskable icons keep the mark inside the safe circle (40% of the icon from the centre).
    box = s * (0.60 if maskable else 0.70)
    off = (s - box) / 2
    unit = box / 60

    def pt(x: float, y: float) -> tuple[float, float]:
        return off + x * unit, off + y * unit

    # Stroke the line with closely spaced round dabs: a thick polyline in Pillow leaves notches at every joint.
    half = STROKE * unit / 2
    for seg in LOOPS:
        for x, y in bezier(*seg, n=320):
            cx, cy = pt(x, y)
            d.ellipse([cx - half, cy - half, cx + half, cy + half], fill=MAAVU)
    r = DOT_R * unit
    for x, y in DOTS:
        cx, cy = pt(x, y)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=MAAVU)
    return img.resize((size, size), Image.LANCZOS)


def save(img: Image.Image, name: str) -> None:
    # Two colours plus their soft edges fit in a 48-colour palette: the same picture at about a seventh of the size.
    img.quantize(colors=48, method=Image.Quantize.FASTOCTREE).save(OUT / name, optimize=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    save(draw(192, False), "icon-192.png")
    save(draw(512, False), "icon-512.png")
    save(draw(512, True), "maskable-512.png")
    print("wrote", ", ".join(f"{p.name} ({p.stat().st_size // 1024} KB)" for p in sorted(OUT.glob("*.png"))))


if __name__ == "__main__":
    main()
