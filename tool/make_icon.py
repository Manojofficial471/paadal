"""Paadal app icon: a glossy glowing accent orb with equalizer bars, wrapped
# Regenerate: python3 tool/make_icon.py assets/icon && dart run flutter_launcher_icons
in a glass rim, on a dark background with an accent glow — the same visual
language as the app's nav orb and glass UI."""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = sys.argv[1]
S = 2048                      # render at 2x, downsample to 1024
C = S // 2
ACCENT = (29, 185, 84)
LIGHT = (150, 248, 175)
DEEP = (6, 128, 118)   # teal: green-to-teal depth
BG_EDGE = (7, 9, 8)
BG_CENTER = (10, 46, 38)

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))

def radial_bg(size):
    img = Image.new("RGB", (size, size), BG_EDGE)
    px = img.load()
    cx, cy = size * .5, size * .44
    maxd = size * .78
    for y in range(size):
        for x in range(size):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** .5 / maxd
            px[x, y] = lerp(BG_CENTER, BG_EDGE, min(1, d) ** .8)
    return img

def circle_mask(size, cx, cy, r, blur=0):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m

def vertical_gradient(size, top, mid, bottom):
    g = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(g)
    for y in range(size):
        t = y / size
        col = lerp(top, mid, t / .5) if t < .5 else lerp(mid, bottom, (t - .5) / .5)
        d.line([(0, y), (size, y)], fill=col)
    return g

def layer_orb(size, transparent):
    """Orb + rim + rings (+ glow/shadow when not transparent)."""
    base = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    r = int(size * .27)

    # Faint "sound wave" rings.
    rings = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rings)
    for k, (rr, a) in enumerate([(.39, 46), (.455, 26)]):
        R = int(size * rr)
        rd.ellipse((C - R, C - R, C + R, C + R), outline=(255, 255, 255, a),
                   width=int(size * .006))
    base = Image.alpha_composite(base, rings)

    # Drop shadow under the orb.
    sh = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sh.putalpha(circle_mask(size, C, C + int(size * .04), r, blur=size * .03)
                .point(lambda v: int(v * .6)))
    base = Image.alpha_composite(base, sh)

    # Glass rim ring (brighter on top), like the UI's GlassSurface rim.
    rim_r = int(size * .315)
    rim_band = ImageChops.subtract(
        circle_mask(size, C, C, rim_r), circle_mask(size, C, C, rim_r - int(size * .014)))
    rim_col = vertical_gradient(size, (255, 255, 255), (200, 255, 220), (60, 90, 70))
    rim = rim_col.convert("RGBA")
    alpha_grad = Image.linear_gradient("L").resize((size, size)).point(lambda v: int(150 - v * .45))
    rim.putalpha(ImageChops.multiply(rim_band, alpha_grad))
    base = Image.alpha_composite(base, rim)

    # Orb body: vertical accent gradient.
    body = vertical_gradient(size, LIGHT, ACCENT, DEEP).convert("RGBA")
    body.putalpha(circle_mask(size, C, C, r))
    base = Image.alpha_composite(base, body)

    # Specular gloss on the upper half.
    gloss = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    gm = Image.new("L", (size, size), 0)
    ImageDraw.Draw(gm).ellipse((C - r * .72, C - r * .92, C + r * .72, C - r * .05), fill=90)
    gm = ImageChops.multiply(gm.filter(ImageFilter.GaussianBlur(size * .02)), circle_mask(size, C, C, r))
    gloss.putalpha(gm)
    base = Image.alpha_composite(base, gloss)

    # Thin inner rim highlight.
    inner = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(inner).ellipse((C - r, C - r, C + r, C + r),
                                  outline=(255, 255, 255, 90), width=int(size * .006))
    base = Image.alpha_composite(base, inner)

    # Equalizer bars (white, rounded) with a soft shadow.
    bars = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bars)
    heights = [.42, .70, 1.0, .62, .36]
    bw = int(size * .042)
    gap = int(size * .028)
    maxh = int(size * .25)
    total = len(heights) * bw + (len(heights) - 1) * gap
    x0 = C - total // 2
    for i, h in enumerate(heights):
        hh = int(maxh * h)
        x = x0 + i * (bw + gap)
        bd.rounded_rectangle((x, C - hh // 2, x + bw, C + hh // 2), radius=bw // 2,
                             fill=(255, 255, 255, 255))
    bshadow = Image.new("RGBA", (size, size), (0, 40, 15, 0))
    bshadow.putalpha(bars.getchannel("A").filter(ImageFilter.GaussianBlur(size * .012))
                     .point(lambda v: int(v * .55)))
    bshadow = bshadow.transform(bshadow.size, Image.AFFINE, (1, 0, 0, 0, 1, -int(size * .008)))
    base = Image.alpha_composite(base, bshadow)
    base = Image.alpha_composite(base, bars)
    return base

def glow(size):
    g = Image.new("RGBA", (size, size), ACCENT + (0,))
    g.putalpha(circle_mask(size, C, C, int(size * .33), blur=size * .09)
               .point(lambda v: int(v * .75)))
    return g

def down(img):
    return img.resize((1024, 1024), Image.LANCZOS)

bg = radial_bg(S).convert("RGBA")
bg_glow = Image.alpha_composite(bg, glow(S))

# 1) Full opaque icon (iOS + legacy Android).
full = Image.alpha_composite(bg_glow, layer_orb(S, False))
down(full).convert("RGB").save(f"{OUT}/app_icon.png")

# 2) Android adaptive background (glow, no orb).
down(bg_glow).convert("RGB").save(f"{OUT}/app_icon_background.png")

# 3) Android adaptive foreground: orb scaled into the 66% safe zone.
fg = layer_orb(S, True)
fg_small = fg.resize((int(S * .9), int(S * .9)), Image.LANCZOS)  # orb+rim within the 66% safe zone
canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
off = (S - fg_small.width) // 2
canvas.paste(fg_small, (off, off), fg_small)
down(canvas).save(f"{OUT}/app_icon_foreground.png")
print("ok")
