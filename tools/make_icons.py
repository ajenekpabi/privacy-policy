"""Draws the app icon, splash logo and Play Store graphics from the game's own
bottle artwork.

    python3 tools/make_icons.py        (needs: pip install pillow)

Writes assets/icon/*, assets/splash/* and store/*. Then run, in your project:
    dart run flutter_launcher_icons
    dart run flutter_native_splash:create
"""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
PALETTE = [(229, 57, 53), (251, 140, 0), (253, 216, 53), (156, 204, 101), (46, 155, 79),
           (0, 172, 193), (66, 165, 245), (57, 73, 171), (142, 36, 170), (240, 98, 146), (141, 110, 99)]
SS = 2  # supersampling for smooth edges


def shape_mask(w, h):
    """Bottle outline: small top corners, big round bottom."""
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, w - 1, h // 2], radius=int(w * 0.14), corners=(True, True, False, False), fill=255)
    d.rounded_rectangle([0, h // 2 - 2, w - 1, h - 1], radius=int(w * 0.45), corners=(False, False, True, True), fill=255)
    return m


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def bottle(w, h, layers, capped=False, silhouette=False):
    """One bottle as an RGBA image of size (w, h)."""
    w, h = w * SS, h * SS
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    outer = shape_mask(w, h)
    if silhouette:  # solid white shape with thin gaps between the layers
        img.paste((255, 255, 255, 255), (0, 0), outer)
        d = ImageDraw.Draw(img)
        seg = h / 4.4
        for i in range(1, 4):
            y = int(h - seg * i - h * 0.04)
            d.rectangle([0, y - 3 * SS, w, y + 3 * SS], fill=(0, 0, 0, 0))
        return img.resize((w // SS, h // SS), Image.LANCZOS)

    pad = int(w * 0.07)
    inner = Image.new("L", (w, h), 0)
    inner.paste(shape_mask(w - 2 * pad, h - 2 * pad), (pad, pad))
    # glass: white rim, faint tint inside
    img.paste((255, 255, 255, 235), (0, 0), outer)
    clear = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    img.paste(clear, (0, 0), inner)
    img.paste((255, 255, 255, 36), (0, 0), inner)
    # liquid layers
    top = int(h * 0.17)
    seg = (h - pad - top) / 4
    liquid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ld = ImageDraw.Draw(liquid)
    for i, ci in enumerate(layers):
        y1 = h - pad - seg * i
        y0 = y1 - seg
        c = PALETTE[ci]
        ld.rectangle([0, int(y0), w, int(y1) + 1], fill=c + (255,))
        ld.rectangle([int(w * 0.62), int(y0), w, int(y1) + 1], fill=shade(c, 0.86) + (255,))
        ld.rectangle([0, int(y0), int(w * 0.3), int(y1) + 1], fill=shade(c, 1.12) + (255,))
        if i:
            ld.line([0, int(y1), w, int(y1)], fill=(0, 0, 0, 40), width=max(1, SS))
    img.paste(liquid, (0, 0), ImageChops.multiply(inner, liquid.split()[3]))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([int(w * 0.17), int(h * 0.1), int(w * 0.28), int(h * 0.72)],
                        radius=int(w * 0.05), fill=(255, 255, 255, 70))
    out = Image.new("RGBA", (w, int(h * 1.12)), (0, 0, 0, 0))
    out.paste(img, (0, int(h * 0.12)))
    if capped:
        c = shade(PALETTE[layers[0]], 0.95)
        ImageDraw.Draw(out).rounded_rectangle([int(w * 0.14), int(h * 0.02), int(w * 0.86), int(h * 0.17)],
                                              radius=int(w * 0.08), fill=c + (255,))
    return out.resize((w // SS, out.height // SS), Image.LANCZOS)


def star(size, color=(255, 193, 7, 255)):
    import math
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    pts = []
    for i in range(10):
        r = s / 2 * (1 if i % 2 == 0 else 0.45)
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((s / 2 + r * math.cos(a), s / 2 + r * math.sin(a)))
    ImageDraw.Draw(img).polygon(pts, fill=color)
    return img.resize((size, size), Image.LANCZOS)


def gradient(w, h, top=(43, 23, 96), bottom=(112, 52, 160)):
    g = Image.new("RGB", (w, h))
    px = g.load()
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return g


def trio(w, silhouette=False):
    """Three bottles: mixed, finished + capped, mixed (+ a star). Transparent bg."""
    bw = int(w * 0.27)
    bh = int(bw * 2.75)
    gap = int(w * 0.055)
    total = bw * 3 + gap * 2
    parts = [bottle(bw, bh, [6, 0, 6, 2], silhouette=silhouette),
             bottle(bw, bh, [4, 4, 4, 4], capped=True, silhouette=silhouette),
             bottle(bw, bh, [9, 8, 9, 1], silhouette=silhouette)]
    H = max(p.height for p in parts)
    sheet = Image.new("RGBA", (total, H + int(bw * 0.9)), (0, 0, 0, 0))
    x = 0
    for i, p in enumerate(parts):
        yoff = sheet.height - p.height - (int(bw * 0.15) if i != 1 else 0)
        sheet.alpha_composite(p, (x, max(0, yoff)))
        x += bw + gap
    sp = star(int(bw * 0.8), (255, 255, 255, 255) if silhouette else (255, 193, 7, 255))
    sheet.alpha_composite(sp, (bw + gap + (bw - sp.width) // 2, 0))
    return sheet


def centered(sheet, canvas, scale_h):
    """Paste [sheet] centred on a [canvas] x [canvas] transparent image."""
    k = canvas * scale_h / sheet.height
    s = sheet.resize((int(sheet.width * k), int(sheet.height * k)), Image.LANCZOS)
    img = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    img.alpha_composite(s, ((canvas - s.width) // 2, (canvas - s.height) // 2))
    return img


def font(size, bold=True):
    for p in ("/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf",
              "/usr/share/fonts/opentype/inter/Inter-Bold.otf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def save(img, rel):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print(f"{rel:46s} {img.size[0]}x{img.size[1]}")


if __name__ == "__main__":
    N = 1024
    trio_art = trio(1000)
    # adaptive icon foreground: artwork kept inside the central safe zone (~60%)
    save(centered(trio_art, N, 0.50), "assets/icon/icon_foreground.png")
    # monochrome (Android 13 themed icons)
    save(centered(trio(1000, silhouette=True), N, 0.50), "assets/icon/icon_monochrome.png")
    # full legacy icon = background + artwork
    full = gradient(N, N).convert("RGBA")
    full.alpha_composite(centered(trio_art, N, 0.56))
    save(full.convert("RGB"), "assets/icon/icon.png")
    # splash logo (transparent)
    save(centered(trio_art, 768, 0.62), "assets/splash/splash_logo.png")
    # Play Store: 512 icon and 1024x500 feature graphic
    save(full.convert("RGB").resize((512, 512), Image.LANCZOS), "store/icon_512.png")
    fg = gradient(1024, 500, (35, 18, 82), (122, 58, 170)).convert("RGBA")
    art = trio(1000)
    k = 400 / art.height
    art = art.resize((int(art.width * k), 400), Image.LANCZOS)
    fg.alpha_composite(art, (1024 - art.width - 70, 60))
    d = ImageDraw.Draw(fg)
    d.text((70, 150), "Color Sort", font=font(104), fill=(255, 255, 255, 255))
    d.text((74, 280), "Pour. Match. Relax.", font=font(44), fill=(255, 214, 102, 255))
    d.text((74, 350), "Play offline, anytime", font=font(30), fill=(235, 225, 255, 255))
    save(fg.convert("RGB"), "store/feature_graphic_1024x500.png")
