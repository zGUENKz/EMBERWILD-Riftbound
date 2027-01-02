# Street floors and building fronts for the four districts. Run from the repo root.
import random
from PIL import Image, ImageDraw

S = 128
OUT = "assets/textures/stage%d_%s.png"
def rgb(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5))
def shade(c, k): return tuple(max(0, min(255, int(v * k))) for v in c)
def grain(im, rnd, amount=0.035, cell=2):
    px = im.load()
    for y in range(0, S, cell):
        for x in range(0, S, cell):
            k = 1 + rnd.uniform(-amount, amount)
            for yy in range(y, y + cell):
                for xx in range(x, x + cell):
                    px[xx, yy] = shade(px[xx, yy], k)
    return im

def bricks(base, joint, row, widths, rnd, vary=0.07):
    """Tileable running bond of paving stones."""
    im = Image.new("RGB", (S, S), joint); d = ImageDraw.Draw(im)
    for r in range(S // row):
        x = start = rnd.randrange(0, 30)
        while x < start + S:
            w = min(rnd.choice(widths), start + S - x)
            if w < 4:
                break
            c = shade(base, 1 + rnd.uniform(-vary, vary))
            for ox in (0, -S):  # wrap around the tile edge
                d.rectangle((x + ox + 1, r * row + 1, x + ox + w - 2, r * row + row - 2), fill=c)
                d.line((x + ox + 1, r * row + 1, x + ox + w - 2, r * row + 1), fill=shade(c, 1.08))
            x += w
    return im

def cracks(im, rnd, colour, count):
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rnd.randrange(16, S - 40), rnd.randrange(16, S - 40)
        pts = [(x, y)]
        for _ in range(5):
            x += rnd.randrange(-2, 9); y += rnd.randrange(-4, 7); pts.append((x, y))
        d.line(pts, fill=colour)
    return im

def floors(stage, rnd):
    if stage == 0:   # pale limestone plaza, cobbled street
        a = cracks(bricks(rgb("#9d9786"), rgb("#7a7467"), 32, [32, 48], rnd, .05), rnd, rgb("#807a6c"), 3)
        b = bricks(rgb("#827b6d"), rgb("#57524a"), 16, [16, 22], rnd, .09)
    elif stage == 1: # warm terrazzo squares and red brick street
        a = bricks(rgb("#8f7458"), rgb("#6d5540"), 32, [32], rnd, .06)
        d = ImageDraw.Draw(a)
        for _ in range(260):
            x, y = rnd.randrange(S), rnd.randrange(S)
            d.point((x, y), fill=rgb(rnd.choice(["#c9ac82", "#5d3a34", "#a78d6a"])))
        b = bricks(rgb("#7c463c"), rgb("#4d2c27"), 16, [28, 32], rnd, .1)
    elif stage == 2: # wet harbour stone with puddles, plank walk
        a = bricks(rgb("#55737a"), rgb("#354c53"), 32, [40, 56], rnd, .07)
        d = ImageDraw.Draw(a)
        for _ in range(4):
            x, y = rnd.randrange(10, 90), rnd.randrange(10, 100)
            d.ellipse((x, y, x + rnd.randrange(18, 34), y + rnd.randrange(8, 16)), fill=rgb("#466a76"))
            d.line((x + 6, y + 4, x + 14, y + 4), fill=rgb("#8fb4bc"))
        b = bricks(rgb("#6b5a46"), rgb("#33291f"), 16, [64, 96], rnd, .09)
    else:            # cracked night asphalt shot through with rift light
        a = cracks(bricks(rgb("#48405c"), rgb("#332d44"), 32, [32, 48, 64], rnd, .06), rnd, rgb("#8a5cc0"), 3)
        b = cracks(bricks(rgb("#3b354c"), rgb("#28232f"), 32, [64], rnd, .04), rnd, rgb("#6c4898"), 4)
    return grain(a, rnd), grain(b, rnd)

FRONTS = [("#cbb898", "#a8452f", "#ffe2a0"), ("#8c3742", "#d9a845", "#ffd27a"),
          ("#3f6b70", "#c8702f", "#aef0e4"), ("#4a3d66", "#8a62c0", "#d890ff")]

def front(stage, rnd):
    """One 3.2 m bay: plinth, shop-height window, awning or lintel, cornice."""
    wall, trim, lamp = map(rgb, FRONTS[stage])
    im = bricks(wall, shade(wall, .78), 8, [16, 20], rnd, .05); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, S, 9), fill=shade(wall, 1.22)); d.rectangle((0, 10, S, 13), fill=trim)
    d.rectangle((0, 108, S, S), fill=shade(wall, .6)); d.line((0, 108, S, 108), fill=shade(wall, 1.1))
    for x0 in (0, 116):   # pilasters
        d.rectangle((x0, 10, x0 + 11, S), fill=shade(wall, .88))
        d.line((x0 + 3, 20, x0 + 3, 104), fill=shade(wall, 1.15)); d.line((x0 + 8, 20, x0 + 8, 104), fill=shade(wall, .66))
    d.rectangle((30, 40, 97, 100), fill=shade(wall, .45))
    d.rectangle((34, 44, 93, 96), fill=shade(lamp, .82)); d.rectangle((34, 44, 93, 58), fill=lamp)
    for x in (53, 73): d.rectangle((x, 44, x + 2, 96), fill=shade(wall, .45))
    d.rectangle((34, 68, 93, 70), fill=shade(wall, .45))
    for i, x in enumerate(range(26, 102, 10)):   # striped awning
        d.polygon([(x, 28), (x + 10, 28), (x + 10, 41), (x + 5, 45), (x, 41)], fill=trim if i % 2 == 0 else shade(wall, 1.25))
    d.rectangle((28, 100, 99, 104), fill=shade(wall, 1.2))
    return grain(im, rnd, .025)

def tower(stage, rnd):
    """Distant facade: small windows, some lit."""
    wall, trim, lamp = map(rgb, FRONTS[stage])
    base = shade(wall, .52); im = Image.new("RGB", (S, S), base); d = ImageDraw.Draw(im)
    for y in range(0, S, 32):
        d.line((0, y, S, y), fill=shade(base, 1.3))
        for x in range(0, S, 32):
            lit = rnd.random() < .38
            d.rectangle((x + 9, y + 8, x + 22, y + 25), fill=shade(lamp, .8) if lit else shade(base, .6))
            d.line((x + 15, y + 8, x + 15, y + 25), fill=shade(base, .8))
    return grain(im, rnd, .03)

for stage in range(4):
    rnd = random.Random(40 + stage)
    a, b = floors(stage, rnd)
    a.save(OUT % (stage, "floor_a")); b.save(OUT % (stage, "floor_b"))
    front(stage, rnd).save(OUT % (stage, "front")); tower(stage, rnd).save(OUT % (stage, "tower"))
