"""Generira ikonu aplikacije (assets/icon/icon.png i icon_foreground.png).

Pokretanje: python tool/generate_icon.py

Motiv: feniks raširenih krila u plamenu (amber -> pink -> violet) na tamnoj
zvjezdanoj pozadini. icon_foreground.png je proziran (za adaptivne ikone).
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "icon"
S = 2048  # crtamo u dvostrukoj rezoluciji pa smanjimo na 1024

AMBER = (251, 191, 36, 255)
GOLD = (253, 224, 71, 255)
ORANGE = (249, 115, 22, 255)
RED = (244, 63, 94, 255)
PINK = (236, 72, 153, 255)
VIOLET = (167, 139, 250, 255)
CYAN = (34, 211, 238, 255)
WHITE = (255, 255, 255, 255)
DEEP = (127, 29, 29, 255)


def rgba(color: tuple[int, int, int, int], alpha: float) -> tuple[int, int, int, int]:
    return (color[0], color[1], color[2], max(0, min(255, int(round(alpha * 255)))))


def lerp(a: tuple[int, ...], b: tuple[int, ...], t: float) -> tuple[int, int, int, int]:
    t = max(0.0, min(1.0, t))
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3)) + (255,)


def bezier(p0, p1, p2, steps: int = 16):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        pts.append(
            (
                u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
                u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1],
            )
        )
    return pts


def tapered(draw, P, points, w0: float, w1: float, color, alpha: float = 1.0):
    """Prevuce krivulju (polyline) u zašiljeni oblik promjenjive širine."""
    n = len(points)
    left, right = [], []
    for i, (x, y) in enumerate(points):
        t = i / (n - 1)
        # Širina se sužava prema vrhu (malo konveksno).
        w = (w0 + (w1 - w0) * (t ** 0.85)) / 2
        if i == 0:
            tx, ty = points[1][0] - x, points[1][1] - y
        elif i == n - 1:
            tx, ty = x - points[i - 1][0], y - points[i - 1][1]
        else:
            tx, ty = points[i + 1][0] - points[i - 1][0], points[i + 1][1] - points[i - 1][1]
        ln = math.hypot(tx, ty) or 1.0
        nx, ny = -ty / ln, tx / ln
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    poly = left + right[::-1]
    draw.polygon([P(*p) for p in poly], fill=rgba(color, alpha))


def build_emblem(size: int, scale: float) -> Image.Image:
    """Feniks na prozirnoj podlozi, skaliran oko središta (1024, 1024)."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = size / 2
    k = size / 2048 * scale

    def P(x: float, y: float) -> tuple[float, float]:
        return (c + (x - 1024) * k, c + (y - 1024) * k)

    # --- Rep: pet plamenih pera prema dolje ----------------------------------
    tail_specs = [
        ((960, 1480), (760, 1660), (700, 1900), 120, 10, RED, PINK),
        ((990, 1500), (880, 1700), (860, 1960), 130, 12, ORANGE, PINK),
        ((1024, 1510), (1024, 1740), (1024, 2000), 140, 12, AMBER, RED),
        ((1058, 1500), (1168, 1700), (1188, 1960), 130, 12, ORANGE, PINK),
        ((1088, 1480), (1288, 1660), (1348, 1900), 120, 10, RED, PINK),
    ]
    for p0, p1, p2, w0, w1, col_a, col_b in tail_specs:
        pts = bezier(p0, p1, p2, 18)
        tapered(d, P, pts, w0, w1, col_a)
        # vrući vrh
        tapered(d, P, pts[len(pts) // 2 :], w0 * 0.46, w1, col_b, 0.92)
        tapered(d, P, pts[len(pts) // 2 :], w0 * 0.16, w1 * 0.6, GOLD, 0.8)

    # --- Krila: sedam pera po strani -----------------------------------------
    shoulder_x, shoulder_y = 140.0, 1150.0
    angles = [-12, 4, 20, 36, 52, 68, 84]  # kut od vertikale prema van
    length_factors = [0.70, 0.84, 0.94, 1.0, 0.97, 0.88, 0.76]
    base_widths = [120, 130, 140, 150, 145, 130, 110]
    tip_widths = [16, 16, 18, 18, 16, 15, 12]
    max_len = 760.0

    for side in (-1.0, 1.0):
        base = (1024 + side * shoulder_x, shoulder_y)
        for i in range(7):
            a = math.radians(angles[i])
            length = max_len * length_factors[i]
            dx = side * math.sin(a)
            dy = -math.cos(a)
            tip = (base[0] + dx * length, base[1] + dy * length)
            # Blagi zavoj prema gore (pero se savija kao plamen).
            bend = (base[0] + dx * length * 0.6 - side * 40, base[1] + dy * length * 0.56)
            pts = bezier(base, bend, tip, 18)
            inner = lerp(GOLD, AMBER, i / 6)
            outer = lerp(ORANGE, PINK, max(0.0, (i - 1) / 5))
            if i >= 5:
                outer = lerp(outer, VIOLET, 0.28)
            tapered(d, P, pts, base_widths[i], tip_widths[i], inner)
            tapered(d, P, pts[6:], base_widths[i] * 0.72, tip_widths[i], outer, 0.95)
            tapered(d, P, pts[10:], base_widths[i] * 0.34, tip_widths[i] * 0.7, GOLD, 0.85)
            # Tamniji donji rub pera za dubinu.
            tapered(d, P, pts[8:], base_widths[i] * 0.10, 3, RED, 0.55)

    # --- Tijelo ---------------------------------------------------------------
    body = [
        (1024, 900), (1130, 990), (1210, 1140), (1230, 1320), (1180, 1480),
        (1100, 1590), (1024, 1640), (948, 1590), (868, 1480), (818, 1320),
        (838, 1140), (918, 990),
    ]  # fmt: skip
    d.polygon([P(*p) for p in body], fill=DEEP)
    inner_body = [
        (1024, 918), (1118, 1000), (1190, 1142), (1208, 1312), (1162, 1462),
        (1090, 1566), (1024, 1610), (958, 1566), (886, 1462), (840, 1312),
        (858, 1142), (930, 1000),
    ]  # fmt: skip
    d.polygon([P(*p) for p in inner_body], fill=ORANGE)
    core_body = [
        (1024, 960), (1096, 1046), (1150, 1168), (1160, 1310), (1124, 1430),
        (1070, 1512), (1024, 1540), (978, 1512), (924, 1430), (888, 1310),
        (898, 1168), (952, 1046),
    ]  # fmt: skip
    d.polygon([P(*p) for p in core_body], fill=AMBER)
    heart = [
        (1024, 1060), (1078, 1160), (1096, 1280), (1070, 1392), (1024, 1448),
        (978, 1392), (952, 1280), (970, 1160),
    ]  # fmt: skip
    d.polygon([P(*p) for p in heart], fill=GOLD)
    d.ellipse([*P(1024 - 46, 1250 - 120), *P(1024 + 46, 1250 + 120)], fill=rgba(WHITE, 0.92))

    # --- Prsa: sitna pera preko prijelaza krila i tijela ----------------------
    for side in (-1.0, 1.0):
        for i in range(3):
            p0 = (1024 + side * (110 + i * 26), 1120 + i * 22)
            p2 = (1024 + side * (250 + i * 70), 1190 + i * 44)
            p1 = ((p0[0] + p2[0]) / 2, p0[1] + 20)
            tapered(d, P, bezier(p0, p1, p2, 10), 84 - i * 8, 12, lerp(GOLD, ORANGE, i / 3), 0.96)

    # --- Vrat i glava ---------------------------------------------------------
    d.polygon([P(968, 930), P(1080, 930), P(1052, 1010), P(996, 1010)], fill=ORANGE)
    d.ellipse([*P(1024 - 112, 842 - 108), *P(1024 + 112, 842 + 108)], fill=ORANGE)
    d.ellipse([*P(1024 - 88, 832 - 84), *P(1024 + 88, 832 + 84)], fill=AMBER)
    d.ellipse([*P(1024 - 52, 824 - 48), *P(1024 + 52, 824 + 48)], fill=GOLD)

    # Kljun prema lijevo.
    d.polygon([P(934, 800), P(770, 858), P(930, 892), P(960, 850)], fill=GOLD)
    d.polygon([P(900, 846), P(770, 858), P(930, 892)], fill=ORANGE)
    d.line([P(930, 862), P(788, 860)], fill=rgba(DEEP, 0.8), width=max(1, int(7 * k)))

    # Oko (cyan iskra).
    d.ellipse([*P(1004 - 26, 812 - 26), *P(1004 + 26, 812 + 26)], fill=rgba((6, 18, 40, 255), 1.0))
    d.ellipse([*P(1002 - 15, 810 - 15), *P(1002 + 15, 810 + 15)], fill=CYAN)
    d.ellipse([*P(998 - 6, 806 - 6), *P(998 + 6, 806 + 6)], fill=WHITE)

    # Kreste: tri plamena pera prema gore i natrag.
    crest = [
        ((1030, 760), (1060, 650), (1130, 520), 78, 8, ORANGE, GOLD),
        ((1050, 768), (1150, 690), (1250, 590), 70, 8, RED, PINK),
        ((1066, 792), (1190, 760), (1310, 720), 58, 7, PINK, VIOLET),
    ]
    for p0, p1, p2, w0, w1, col_a, col_b in crest:
        pts = bezier(p0, p1, p2, 14)
        tapered(d, P, pts, w0, w1, col_a)
        tapered(d, P, pts[5:], w0 * 0.55, w1, col_b, 0.9)

    return img


def build_background() -> Image.Image:
    bg = Image.new("RGBA", (S, S), (5, 7, 15, 255))
    grad = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    for y in range(S):
        t = y / (S - 1)
        r = int(18 + (5 - 18) * t)
        g = int(14 + (7 - 14) * t)
        b = int(36 + (15 - 36) * t)
        gd.line([(0, y), (S, y)], fill=(r, g, b, 255))
    bg.alpha_composite(grad)

    halo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse([S * 0.18, S * 0.2, S * 0.82, S * 0.84], fill=(251, 146, 60, 70))
    hd.ellipse([S * 0.55, S * 0.62, S * 1.02, S * 1.05], fill=(236, 72, 153, 46))
    hd.ellipse([S * 0.02, S * 0.08, S * 0.42, S * 0.46], fill=(34, 211, 238, 34))
    bg.alpha_composite(halo.filter(ImageFilter.GaussianBlur(S * 0.07)))

    rng = random.Random(1980)
    stars = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stars)
    for _ in range(140):
        x = rng.uniform(0, S)
        y = rng.uniform(0, S)
        r = rng.uniform(2, 6)
        alpha = int(rng.uniform(70, 220))
        if rng.random() < 0.3:
            color = (34, 211, 238, alpha)
        elif rng.random() < 0.25:
            color = (253, 224, 71, alpha)
        else:
            color = (255, 255, 255, alpha)
        sd.ellipse([x - r, y - r, x + r, y + r], fill=color)
    bg.alpha_composite(stars)
    return bg


def reverse_mask() -> None:
    """Placeholder da PIL optimizacija ne izbaci neiskorišteni import."""
    return None


def icon_scene() -> Image.Image:
    bg = build_background()
    emblem = build_emblem(S, 0.86)
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    glow.alpha_composite(emblem)
    blurred = glow.filter(ImageFilter.GaussianBlur(S * 0.022))
    bg.alpha_composite(blurred)
    bg.alpha_composite(blurred)
    # Blagi odsjaj u sredini.
    bg.alpha_composite(emblem)
    return bg.resize((1024, 1024), Image.LANCZOS)


def foreground_scene() -> Image.Image:
    emblem = build_emblem(S, 0.66)
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    glow.alpha_composite(emblem)
    blurred = glow.filter(ImageFilter.GaussianBlur(S * 0.02))
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.alpha_composite(blurred)
    out.alpha_composite(blurred)
    out.alpha_composite(emblem)
    return out.resize((1024, 1024), Image.LANCZOS)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    icon = icon_scene()
    icon.convert("RGB").save(OUT / "icon.png", optimize=True)
    foreground_scene().save(OUT / "icon_foreground.png", optimize=True)

    # Web (PWA) ikone, favicon i maskabilne ikone.
    web = OUT.parent.parent / "web"
    icons = web / "icons"
    icons.mkdir(parents=True, exist_ok=True)
    icon.save(web / "favicon.png", sizes=[(48, 48)], optimize=True)
    icon.resize((192, 192), Image.LANCZOS).save(icons / "Icon-192.png", optimize=True)
    icon.resize((512, 512), Image.LANCZOS).save(icons / "Icon-512.png", optimize=True)

    # Maskabilna: pozadina preko cijele povrsine, motiv unutar sigurne zone.
    mask_bg = build_background()
    emblem = build_emblem(S, 0.60)
    mask_bg.alpha_composite(emblem)
    mask = mask_bg.resize((512, 512), Image.LANCZOS)
    mask.save(icons / "Icon-maskable-512.png", optimize=True)
    mask.resize((192, 192), Image.LANCZOS).save(
        icons / "Icon-maskable-192.png", optimize=True
    )
    print("Ikone generirane u", OUT, "i", icons)


if __name__ == "__main__":
    main()
