"""Appends extra detective animations below the existing sprite atlas.
Usage: python3 append_detective_anims.py <folder of y_<anim>_<dir>_<frame>.png 288px renders>"""
import json, sys
from PIL import Image, ImageEnhance, ImageFilter
SRC = sys.argv[1]
AN = {'run': 8, 'aim': 4, 'cast': 6, 'stagger': 4, 'respawn': 6, 'interact': 5, 'pickup': 6}
ANCHOR = (144, 204)  # feet point inside a 288px render, matching the existing atlas
base = Image.open('assets/sprites/detective.png').convert('RGBA')
data = json.load(open('assets/sprites/detective.json'))
assert 'run' not in data['anims'], 'already appended'
opaque = [p[:3] for p in base.getdata() if p[3] > 127 and sum(p[:3]) > 60]
opaque += [(56, 200, 240), (154, 92, 240), (224, 165, 48)] * (len(opaque) // 300)
strip = Image.new('RGB', (512, len(opaque) // 512 + 1), opaque[0])
strip.putdata(opaque + [opaque[0]] * (512 * strip.height - len(opaque)))
palette = strip.quantize(48, method=Image.MEDIANCUT)
x, y, row = 0, base.height + 1, 0
placed = []
for name, count in AN.items():
    data['anims'][name] = {}
    for d in range(8):
        frames = []
        for i in range(count):
            im = Image.open(f'{SRC}/y_{name}_{d}_{i}.png').convert('RGBA')
            alpha = im.split()[3].point(lambda v: 255 if v > 127 else 0)
            rgb = ImageEnhance.Contrast(im.convert('RGB')).enhance(1.12)
            q = rgb.quantize(palette=palette, dither=Image.NONE).convert('RGBA')
            q.putalpha(alpha)
            out = rgb.filter(ImageFilter.MinFilter(3)).point(lambda v: int(v * .18) + 4).convert('RGBA')
            out.putalpha(alpha.filter(ImageFilter.MaxFilter(3)))
            out.alpha_composite(q)
            box = out.getbbox()
            part = out.crop(box)
            w, h = part.size
            if x + w > base.width:
                x, y, row = 0, y + row + 1, 0
            placed.append((part, x, y))
            frames.append([x, y, w, h, box[0] - ANCHOR[0], box[1] - ANCHOR[1]])
            x += w + 1
            row = max(row, h)
        data['anims'][name][str(d)] = frames
atlas = Image.new('RGBA', (base.width, y + row + 1))
atlas.paste(base, (0, 0))
for part, px, py in placed:
    atlas.paste(part, (px, py))
atlas.save('assets/sprites/detective.png', optimize=True)
json.dump(data, open('assets/sprites/detective.json', 'w'), separators=(',', ':'))
print(atlas.size)
