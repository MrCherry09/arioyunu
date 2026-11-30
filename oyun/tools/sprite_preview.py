#!/usr/bin/env python3
"""pixel_art.gd içindeki ASCII şablonlarını PNG'ye çizer (oyundaki gibi 1 px kontur ile).

Kullanım:
    python3 tools/sprite_preview.py OUT_DIR [ŞABLON:PALET ...]

Şablon verilmezse PREVIEW listesindeki tüm karakterleri çizer. Her şablon için
<ad>.png (1x, kalite kontrolü için) ve hepsini yan yana koyan sheet.png (6x) üretir.
Kalite kontrolü: .claude/skills/pixel-art-studio/scripts/quality_check.py <ad>.png
"""
import re
import sys
from pathlib import Path

from PIL import Image

SRC = Path(__file__).resolve().parent.parent / "scripts" / "pixel_art.gd"
OUTLINE = (0x18, 0x14, 0x25, 255)

PREVIEW = [
    ("PLAYER_IDLE", "PLAYER_PAL"),
    ("PLAYER_WALK_1", "PLAYER_PAL"), ("PLAYER_WALK_2", "PLAYER_PAL"),
    ("PLAYER_WALK_3", "PLAYER_PAL"), ("PLAYER_WALK_4", "PLAYER_PAL"),
    ("PLAYER_JUMP", "PLAYER_PAL"), ("PLAYER_FALL", "PLAYER_PAL"), ("PLAYER_SLIDE", "PLAYER_PAL"),
    ("MELEK", "MELEK_PAL"), ("MELEK_2", "MELEK_PAL"),
    ("NINE", "NINE_PAL"), ("KESIS", "KESIS_PAL"), ("COCUK", "COCUK_PAL"), ("DAGCI", "DAGCI_PAL"),
    ("SHEPHERD", "SHEPHERD_PAL"), ("MILLER", "MILLER_PAL"), ("FARMER", "FARMER_PAL"),
    ("MINER", "MINER_PAL"), ("RUH", "RUH_PAL"), ("KUS", "KUS_PAL"), ("KUS_2", "KUS_PAL"),
    ("LAMB", "LAMB_PAL"), ("CHICK", "CHICK_PAL"),
]


def parse(text: str):
    arrays, pals = {}, {}
    for m in re.finditer(r"const (\w+) := \[(.*?)\n?\]", text, re.S):
        rows = re.findall(r'"([^"]*)"', m.group(2))
        if rows:
            arrays[m.group(1)] = rows
    for m in re.finditer(r"const (\w+) := \{(.*?)\}", text, re.S):
        pal = {}
        for k, fn, args in re.findall(r'"(\w)":\s*(Color8?)\(([^)]*)\)', m.group(2)):
            vals = [v.strip() for v in args.split(",")]
            if fn == "Color8":
                c = [int(v, 0) for v in vals] + ([255] if len(vals) == 3 else [])
            else:
                c = [round(float(v) * 255) for v in vals] + ([255] if len(vals) == 3 else [])
            pal[k] = tuple(c)
        if pal:
            pals[m.group(1)] = pal
    return arrays, pals


def render(rows, pal, outline=True):
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w + 2, len(rows) + 2), (0, 0, 0, 0))
    px = img.load()
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != "." and ch in pal:
                px[x + 1, y + 1] = pal[ch]
    if outline:
        src = img.copy().load()
        for y in range(img.height):
            for x in range(img.width):
                if src[x, y][3] > 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3] > 127:
                        px[x, y] = OUTLINE
                        break
    return img


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    arrays, pals = parse(SRC.read_text())
    pairs = [tuple(a.split(":")) for a in sys.argv[2:]] or PREVIEW
    imgs = []
    for name, pal in pairs:
        if name not in arrays or pal not in pals:
            print("eksik:", name, pal)
            continue
        rows = arrays[name]
        bad = {ch for r in rows for ch in r if ch != "." and ch not in pals[pal]}
        if bad:
            print(f"{name}: palette olmayan harfler {bad}")
        img = render(rows, pals[pal])
        img.save(out / f"{name}.png")
        imgs.append(img)
    scale, pad = 6, 4
    W = sum(i.width + pad for i in imgs) * scale
    H = max(i.height for i in imgs) * scale
    sheet = Image.new("RGBA", (W, H + 2 * scale), (0x6a, 0x8c, 0x9a, 255))
    x = 0
    for i in imgs:
        big = i.resize((i.width * scale, i.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, H - big.height))
        x += (i.width + pad) * scale
    sheet.save(out / "sheet.png")
    print("ok:", len(imgs), "sprite ->", out / "sheet.png")


if __name__ == "__main__":
    main()
