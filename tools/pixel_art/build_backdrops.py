"""District backdrops: a far painting (320x180, shown 2x) and a tileable drift layer."""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "backdrops")
W, H = 320, 180

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def gradient(top, bottom):
    im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    for y in range(H):
        d.line((0, y, W, y), fill=mix(rgb(top), rgb(bottom), y / (H - 1)))
    return im

def glow(im, xy, r, color, alpha):
    g = Image.new("RGBA", im.size); d = ImageDraw.Draw(g)
    for i in range(6, 0, -1):
        rr = r * i / 6
        d.ellipse((xy[0] - rr, xy[1] - rr * .6, xy[0] + rr, xy[1] + rr * .6), fill=rgb(color) + (int(alpha / 6 * 1.6),))
    im.paste(g, (0, 0), g)

def block(d, x, y, w, h, top, left, right):
    """Isometric prism; (x, y) is the centre of the top face."""
    r = w * .55
    d.polygon([(x - w, y), (x, y + r), (x, y + r + h), (x - w, y + h)], fill=left)
    d.polygon([(x + w, y), (x, y + r), (x, y + r + h), (x + w, y + h)], fill=right)
    d.polygon([(x - w, y), (x, y - r), (x + w, y), (x, y + r)], fill=top)

def windows(d, x, y, w, h, color, rnd, chance):
    for side in (-1, 1):
        for u in range(3, int(w) - 1, 4):
            for v in range(5, int(h) - 2, 6):
                if rnd.random() < chance:
                    px = x + side * u
                    py = y + (w - u) * .55 + v
                    d.line((px, py, px, py + 2), fill=color)

def cloud(im, x, y, s, color, alpha, rnd):
    g = Image.new("RGBA", im.size); d = ImageDraw.Draw(g)
    for _ in range(14):
        cx = x + rnd.uniform(-s, s); cy = y + rnd.uniform(-s * .22, s * .22); r = rnd.uniform(s * .22, s * .5)
        d.ellipse((cx - r, cy - r * .5, cx + r, cy + r * .5), fill=rgb(color) + (alpha,))
    im.paste(g, (0, 0), g)

def cloudreach():
    rnd = random.Random(11); im = gradient("#3f6f9e", "#a9cbe0"); haze = rgb("#8db6d2")
    glow(im, (260, 20), 110, "#fff1c8", 150)
    for _ in range(34): cloud(im, rnd.uniform(0, W), rnd.uniform(20, H), rnd.uniform(16, 36), "#dcebf4", 60, rnd)
    for x, y, s, depth in [(40, 40, 13, .6), (150, 22, 9, .7), (285, 66, 17, .45), (22, 132, 24, .15), (292, 150, 22, .2), (178, 162, 12, .45), (108, 78, 8, .65)]:
        d = ImageDraw.Draw(im); c = lambda h: mix(rgb(h), haze, depth)
        d.polygon([(x - s * 1.5, y + 4), (x + s * 1.5, y + 4), (x + s * .5, y + s * 1.7), (x - s * .2, y + s * 2.4), (x - s * .8, y + s * 1.4)], fill=c("#4d5566"))
        d.polygon([(x, y + 4), (x + s * 1.5, y + 4), (x + s * .5, y + s * 1.7), (x - s * .2, y + s * 2.4)], fill=c("#3a4152"))
        block(d, x, y, s * 1.5, 5, c("#8fae72"), c("#6e8a58"), c("#57704a"))
        for i, (ox, oy, k) in enumerate([(-.55, -.25, .42), (.35, -.4, .55), (.15, .2, .34)]):
            bx, by, bw = x + ox * s, y + oy * s - s * k, s * k * .8
            block(d, bx, by, bw, s * k * 1.4, c("#eee6d4"), c("#d2c8b2"), c("#a89f8e"))
            d.pieslice((bx - bw, by - bw * 1.1, bx + bw, by + bw * .7), 180, 360, fill=c("#c9863f" if i == 1 else "#5f9a92"))
            d.line((bx, by - bw * 1.1, bx, by - bw * 1.9), fill=c("#d9b36a"))
        cloud(im, x, y + s * 1.9, s * 1.6, "#eef5fa", 110, rnd)
    d = ImageDraw.Draw(im)
    for ax, ay in [(226, 38), (60, 100)]:
        d.ellipse((ax - 17, ay - 6, ax + 17, ay + 6), fill=rgb("#b8893e")); d.ellipse((ax - 13, ay - 5, ax + 13, ay), fill=rgb("#d9b36a"))
        d.line((ax - 6, ay + 6, ax - 5, ay + 10), fill=rgb("#4d5566")); d.line((ax + 6, ay + 6, ax + 5, ay + 10), fill=rgb("#4d5566"))
        d.rectangle((ax - 7, ay + 10, ax + 7, ay + 13), fill=rgb("#6e432a"))
    return im

def city(im, rnd, haze, faces, lit, chance, roof):
    rows = [(46, .75, 8), (78, .55, 10), (112, .36, 13), (148, .18, 16), (188, .02, 20)]
    for base, depth, size in rows:
        d = ImageDraw.Draw(im); x = rnd.uniform(-10, 10)
        while x < W + 20:
            w = size * rnd.uniform(.65, 1.15); h = size * rnd.uniform(1.4, 3.6); y = base - h * .6 + rnd.uniform(-8, 8)
            c = [mix(rgb(f), rgb(haze), depth) for f in faces]
            block(d, x, y, w, H - y + 30, *c)
            windows(d, x, y, w, min(70, H - y), mix(rgb(lit), rgb(haze), depth * .7), rnd, chance)
            roof(d, x, y, w, depth, rnd)
            x += w * 2 + rnd.uniform(1, 9)

def gilded():
    rnd = random.Random(23); im = gradient("#3a1626", "#8a4a32"); glow(im, (80, 24), 130, "#ffb45a", 170)
    def roof(d, x, y, w, depth, rnd):
        c = lambda h: mix(rgb(h), rgb("#7a3c38"), depth)
        k = rnd.random()
        if k < .35:
            d.polygon([(x - w, y), (x, y - w * 1.9), (x, y + w * .55)], fill=c("#e0b550"))
            d.polygon([(x + w, y), (x, y - w * 1.9), (x, y + w * .55)], fill=c("#a47a2c"))
        elif k < .6:
            d.pieslice((x - w * .8, y - w * .9, x + w * .8, y + w * .5), 180, 360, fill=c("#d9a441")); d.line((x, y - w * .9, x, y - w * 1.7), fill=c("#ffe08a"))
        else:
            block(d, x, y - 3, w * .55, 4, c("#e0b550"), c("#b8893e"), c("#8a6428"))
    city(im, rnd, "#7a3c38", ("#6a3238", "#4a1f2c", "#32141f"), "#ffd27a", .34, roof)
    g = Image.new("RGBA", im.size); d = ImageDraw.Draw(g)
    for x, dx in [(48, 40), (250, -55), (170, 20)]:
        d.polygon([(x, H), (x + dx - 13, -5), (x + dx + 13, -5)], fill=(255, 220, 140, 26))
    im.paste(g, (0, 0), g)
    return im

def undertow():
    rnd = random.Random(37); im = gradient("#14595c", "#06181f")
    def roof(d, x, y, w, depth, rnd):
        c = lambda h: mix(rgb(h), rgb("#11474d"), depth)
        if rnd.random() < .3:
            d.pieslice((x - w, y - w, x + w, y + w * .6), 180, 360, fill=c("#2f6b5c"))
        for _ in range(int(w)):
            px = x + rnd.uniform(-w, w); py = y + rnd.uniform(-w * .4, w * .4)
            d.line((px, py, px + rnd.uniform(-2, 2), py - rnd.uniform(1, 5)), fill=c("#4f9a6a"))
    city(im, rnd, "#11474d", ("#2a5558", "#17383f", "#0d252d"), "#7fe8c8", .1, roof)
    g = Image.new("RGBA", im.size); d = ImageDraw.Draw(g)
    for x in (20, 88, 150, 214, 290):
        d.polygon([(x, -5), (x + 22, -5), (x + 70, H), (x + 30, H)], fill=(150, 240, 220, 20))
    im.paste(g, (0, 0), g)
    d = ImageDraw.Draw(im)
    for sx, sy, n in [(60, 34, 9), (238, 70, 7), (150, 124, 6)]:
        for _ in range(n):
            x = sx + rnd.uniform(-22, 22); y = sy + rnd.uniform(-10, 10)
            d.ellipse((x, y, x + 5, y + 2), fill=rgb("#07242b")); d.polygon([(x, y + 1), (x - 3, y - 1), (x - 3, y + 3)], fill=rgb("#07242b"))
    # a drowned bell tower
    block(d, 268, 92, 13, 100, rgb("#356a66"), rgb("#1d464a"), rgb("#122e35"))
    d.pieslice((258, 72, 278, 100), 180, 360, fill=rgb("#5a7a66")); glow(im, (268, 104), 16, "#c8ff7a", 150)
    return im

def riftscar():
    rnd = random.Random(53); im = gradient("#090614", "#251340")
    glow(im, (70, 50), 120, "#6a2a9a", 130); glow(im, (262, 128), 110, "#3a2a9a", 130); glow(im, (190, 30), 70, "#a03a8a", 100)
    d = ImageDraw.Draw(im)
    for _ in range(170):
        x, y = rnd.randrange(W), rnd.randrange(H)
        d.point((x, y), fill=mix(rgb("#6a5a90"), rgb("#f4eaff"), rnd.random()))
    for x, y, steps, step in [(-10, 128, 30, 9), (130, -8, 22, 10)]:
        pts = [(x, y)]
        for _ in range(steps):
            x += step + rnd.uniform(-3, 3); y += (3 if step == 9 else 9) + rnd.uniform(-8, 6); pts.append((x, y))
        for width, col in [(7, "#3a1a5e"), (3, "#8a45e0"), (1, "#f4eaff")]:
            d.line(pts, fill=rgb(col), width=width)
    for x, y, s, depth in [(48, 34, 12, .45), (284, 40, 20, .2), (24, 150, 26, 0), (214, 158, 18, .15), (160, 58, 7, .65), (112, 134, 10, .5), (300, 118, 9, .55), (96, 10, 6, .7)]:
        d = ImageDraw.Draw(im); c = lambda h: mix(rgb(h), rgb("#1c1032"), depth)
        d.polygon([(x - s, y), (x - s * .2, y - s * .5), (x + s, y - s * .15), (x + s * .35, y + s * 1.3), (x - s * .15, y + s * 1.9), (x - s * .6, y + s * .8)], fill=c("#3a2f52"))
        d.polygon([(x - s, y), (x - s * .2, y - s * .5), (x + s, y - s * .15), (x + s * .1, y + s * .3)], fill=c("#6a5a82"))
        d.polygon([(x + s * .1, y + s * .3), (x + s, y - s * .15), (x + s * .35, y + s * 1.3)], fill=c("#241a38"))
        if s > 9:
            block(d, x - s * .25, y - s * .9, s * .18, s * .8, c("#8a80a0"), c("#5a5070"), c("#3a3050"))
        for ox in (.25, .55):
            d.polygon([(x + ox * s, y - s * .2), (x + ox * s + s * .1, y - s * (.5 + ox)), (x + ox * s + s * .22, y - s * .15)], fill=c("#c060ff"))
    return im

def drift(name):
    """256x256 tileable foreground-of-background specks."""
    rnd = random.Random(name); im = Image.new("RGBA", (256, 256)); d = ImageDraw.Draw(im)
    def wrapped(fn, x, y):
        for ox in (-256, 0, 256):
            for oy in (-256, 0, 256):
                fn(x + ox, y + oy)
    for i in range({"cloudreach": 9, "gilded": 46, "undertow": 40, "riftscar": 40}[name]):
        x, y, k = rnd.uniform(0, 256), rnd.uniform(0, 256), rnd.random()
        if name == "cloudreach":
            parts = [(rnd.uniform(-20, 20), rnd.uniform(-4, 4), rnd.uniform(6, 13)) for _ in range(7)]
            wrapped(lambda a, b: [d.ellipse((a + px - r, b + py - r * .45, a + px + r, b + py + r * .45), fill=(244, 250, 255, 44)) for px, py, r in parts], x, y)
        elif name == "gilded":
            wrapped(lambda a, b: d.rectangle((a, b, a + (1 if k > .8 else 0), b + (1 if k > .8 else 0)), fill=(255, 214, 120, int(90 + 140 * k))), x, y)
        elif name == "undertow":
            r = 1 + k * 2.5
            wrapped(lambda a, b: d.ellipse((a - r, b - r, a + r, b + r), outline=(170, 245, 230, int(50 + 90 * k))), x, y)
        else:
            if i < 30:
                wrapped(lambda a, b: d.point((a, b), fill=(215, 160, 255, int(120 + 130 * k))), x, y)
            else:
                s = 2 + k * 4
                wrapped(lambda a, b: d.polygon([(a - s, b), (a, b - s * .6), (a + s, b + s * .2), (a, b + s)], fill=(86, 70, 120, 210)), x, y)
    return im

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for fn in (cloudreach, gilded, undertow, riftscar):
        name = fn.__name__
        fn().quantize(48, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB").save(f"{OUT}/{name}.png", optimize=True)
        drift(name).save(f"{OUT}/{name}_drift.png", optimize=True)
