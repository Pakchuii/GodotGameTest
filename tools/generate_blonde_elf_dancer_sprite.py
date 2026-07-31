from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "assets" / "player"
FRAME_W = 48
FRAME_H = 64


C = {
    "outline": (37, 31, 38, 255),
    "line2": (70, 55, 61, 255),
    "skin": (247, 188, 132, 255),
    "skin2": (218, 129, 93, 255),
    "blush": (235, 116, 128, 255),
    "hair0": (132, 83, 30, 255),
    "hair1": (219, 149, 43, 255),
    "hair2": (252, 210, 82, 255),
    "hair3": (255, 236, 136, 255),
    "green0": (23, 92, 76, 255),
    "green1": (38, 151, 119, 255),
    "green2": (88, 219, 169, 255),
    "teal0": (24, 80, 121, 255),
    "teal1": (43, 141, 184, 255),
    "teal2": (91, 217, 224, 255),
    "gold0": (157, 99, 28, 255),
    "gold1": (233, 170, 48, 255),
    "gold2": (255, 224, 93, 255),
    "white": (255, 243, 220, 255),
    "boot": (103, 63, 48, 255),
    "shadow": (0, 0, 0, 45),
    "grid": (190, 190, 190, 255),
    "paper": (252, 251, 248, 255),
}


def rect(d, x, y, w, h, color):
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=C[color])


def px(d, x, y, color):
    d.point((x, y), fill=C[color])


def poly(d, pts, color):
    d.polygon(pts, fill=C[color])


def draw_front(d, ox, oy, frame):
    bob = [0, -1, 0, 1][frame]
    sway = [-1, 0, 1, 0][frame]
    step = [0, 1, 0, -1][frame]
    y = oy + bob

    d.ellipse((ox + 15, oy + 56, ox + 34, oy + 61), fill=C["shadow"])

    poly(d, [(ox + 11 + sway, y + 18), (ox + 18, y + 42), (ox + 13 + sway, y + 53), (ox + 8 + sway, y + 36)], "hair0")
    poly(d, [(ox + 37 + sway, y + 18), (ox + 30, y + 42), (ox + 35 + sway, y + 53), (ox + 40 + sway, y + 36)], "hair0")

    rect(d, ox + 13, y + 14, 22, 18, "outline")
    rect(d, ox + 14, y + 13, 20, 18, "hair1")
    rect(d, ox + 16, y + 11, 16, 6, "hair2")
    rect(d, ox + 18, y + 10, 8, 3, "hair3")
    rect(d, ox + 13, y + 20, 3, 8, "hair0")
    rect(d, ox + 32, y + 19, 3, 9, "hair0")
    rect(d, ox + 16, y + 23, 16, 10, "skin")
    rect(d, ox + 16, y + 31, 16, 2, "skin2")
    rect(d, ox + 17, y + 23, 3, 2, "hair2")
    rect(d, ox + 23, y + 22, 10, 2, "hair2")
    rect(d, ox + 18, y + 27, 2, 2, "outline")
    rect(d, ox + 28, y + 27, 2, 2, "outline")
    px(d, ox + 20, y + 30, "blush")
    px(d, ox + 27, y + 30, "blush")
    rect(d, ox + 22, y + 31, 4, 1, "line2")

    poly(d, [(ox + 12, y + 25), (ox + 6, y + 22), (ox + 10, y + 31)], "outline")
    poly(d, [(ox + 13, y + 25), (ox + 8, y + 23), (ox + 11, y + 30)], "skin")
    poly(d, [(ox + 35, y + 25), (ox + 42, y + 22), (ox + 38, y + 31)], "outline")
    poly(d, [(ox + 34, y + 25), (ox + 40, y + 23), (ox + 37, y + 30)], "skin")

    rect(d, ox + 16, y + 34, 16, 15, "outline")
    rect(d, ox + 17, y + 34, 14, 5, "green0")
    rect(d, ox + 18, y + 35, 12, 4, "green2")
    rect(d, ox + 19, y + 39, 10, 5, "skin")
    rect(d, ox + 16, y + 43, 16, 7, "teal0")
    rect(d, ox + 18, y + 44, 12, 6, "teal1")
    rect(d, ox + 21, y + 34, 6, 2, "gold2")
    px(d, ox + 24, y + 38, "gold1")

    rect(d, ox + 11, y + 35 + step, 5, 15, "outline")
    rect(d, ox + 12, y + 35 + step, 4, 14, "skin")
    rect(d, ox + 32, y + 35 - step, 5, 15, "outline")
    rect(d, ox + 32, y + 35 - step, 4, 14, "skin")
    rect(d, ox + 10, y + 48 + step, 6, 3, "gold1")
    rect(d, ox + 32, y + 48 - step, 6, 3, "gold1")

    rect(d, ox + 18, y + 50 - max(step, 0), 5, 8, "outline")
    rect(d, ox + 19, y + 50 - max(step, 0), 4, 7, "skin")
    rect(d, ox + 17, y + 57 - max(step, 0), 7, 3, "boot")
    rect(d, ox + 26, y + 50 + min(step, 0), 5, 8, "outline")
    rect(d, ox + 26, y + 50 + min(step, 0), 4, 7, "skin")
    rect(d, ox + 25, y + 57 + min(step, 0), 7, 3, "boot")


def draw_back(d, ox, oy, frame):
    bob = [0, -1, 0, 1][frame]
    sway = [1, 0, -1, 0][frame]
    step = [0, -1, 0, 1][frame]
    y = oy + bob

    d.ellipse((ox + 15, oy + 56, ox + 34, oy + 61), fill=C["shadow"])
    rect(d, ox + 13, y + 13, 22, 26, "outline")
    rect(d, ox + 14, y + 12, 20, 27, "hair1")
    rect(d, ox + 16, y + 13, 16, 8, "hair2")
    rect(d, ox + 20, y + 12, 7, 3, "hair3")
    rect(d, ox + 11 + sway, y + 24, 5, 29, "outline")
    rect(d, ox + 12 + sway, y + 24, 5, 28, "hair1")
    rect(d, ox + 32 + sway, y + 24, 5, 29, "outline")
    rect(d, ox + 31 + sway, y + 24, 5, 28, "hair1")
    rect(d, ox + 18, y + 34, 12, 5, "green1")
    rect(d, ox + 16, y + 39, 16, 10, "teal0")
    rect(d, ox + 18, y + 40, 12, 8, "teal1")
    rect(d, ox + 20, y + 37, 8, 2, "gold1")

    rect(d, ox + 11, y + 35 + step, 5, 14, "outline")
    rect(d, ox + 12, y + 35 + step, 4, 13, "skin")
    rect(d, ox + 32, y + 35 - step, 5, 14, "outline")
    rect(d, ox + 32, y + 35 - step, 4, 13, "skin")
    rect(d, ox + 18, y + 50 - max(step, 0), 5, 8, "outline")
    rect(d, ox + 19, y + 50 - max(step, 0), 4, 7, "skin")
    rect(d, ox + 17, y + 57 - max(step, 0), 7, 3, "boot")
    rect(d, ox + 26, y + 50 + min(step, 0), 5, 8, "outline")
    rect(d, ox + 26, y + 50 + min(step, 0), 4, 7, "skin")
    rect(d, ox + 25, y + 57 + min(step, 0), 7, 3, "boot")


def draw_side(d, ox, oy, frame, facing):
    bob = [0, -1, 0, 1][frame]
    step = [0, 1, 0, -1][frame]
    y = oy + bob
    s = 1 if facing == "right" else -1
    cx = ox + 24

    def sx(v):
        return cx + s * v

    def box(x, yy, w, h, color):
        x0 = sx(x)
        if s < 0:
            x0 -= w - 1
        rect(d, x0, yy, w, h, color)

    d.ellipse((ox + 15, oy + 56, ox + 34, oy + 61), fill=C["shadow"])
    box(-11, y + 18, 8, 32, "outline")
    box(-10, y + 19, 7, 31, "hair1")
    box(-8, y + 21, 3, 20, "hair2")

    box(-9, y + 14, 21, 18, "outline")
    box(-8, y + 13, 19, 18, "hair1")
    box(-6, y + 12, 14, 6, "hair2")
    box(-3, y + 11, 7, 3, "hair3")
    box(0, y + 23, 10, 10, "skin")
    box(6, y + 25, 5, 5, "skin")
    box(7, y + 26, 5, 4, "outline")
    box(8, y + 26, 4, 3, "skin")
    box(5, y + 27, 2, 2, "outline")
    px(d, sx(4), y + 30, "blush")

    poly(d, [(sx(-6), y + 25), (sx(-13), y + 22), (sx(-10), y + 31)], "outline")
    poly(d, [(sx(-5), y + 25), (sx(-11), y + 23), (sx(-9), y + 30)], "skin")

    box(-5, y + 34, 13, 15, "outline")
    box(-4, y + 34, 11, 5, "green1")
    box(-3, y + 39, 10, 5, "skin")
    box(-5, y + 43, 13, 7, "teal0")
    box(-3, y + 44, 10, 6, "teal1")
    box(1, y + 34, 4, 2, "gold2")

    box(-9, y + 36 + step, 5, 13, "outline")
    box(-8, y + 36 + step, 4, 12, "skin")
    box(-10, y + 48 + step, 6, 3, "gold1")
    box(6, y + 35 - step, 5, 14, "outline")
    box(6, y + 35 - step, 4, 13, "skin")

    box(-5, y + 50 - max(step, 0), 5, 8, "outline")
    box(-4, y + 50 - max(step, 0), 4, 7, "skin")
    box(-7, y + 57 - max(step, 0), 8, 3, "boot")
    box(5, y + 50 + min(step, 0), 5, 8, "outline")
    box(5, y + 50 + min(step, 0), 4, 7, "skin")
    box(4, y + 57 + min(step, 0), 8, 3, "boot")


def draw_sprite(direction, frame):
    img = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if direction == "front":
        draw_front(d, 0, 0, frame)
    elif direction == "back":
        draw_back(d, 0, 0, frame)
    elif direction == "right":
        draw_side(d, 0, 0, frame, "right")
    else:
        draw_side(d, 0, 0, frame, "left")
    return img


def make_preview(sheet):
    scale = 3
    label_h = 12
    preview = Image.new("RGBA", (sheet.width * scale, sheet.height * scale + label_h), C["paper"])
    d = ImageDraw.Draw(preview)
    for row in range(4):
        for col in range(4):
            x = col * FRAME_W * scale
            y = row * FRAME_H * scale + label_h
            d.rectangle((x, y, x + FRAME_W * scale - 1, y + FRAME_H * scale - 1), outline=C["grid"], width=1)
    preview.alpha_composite(sheet.resize((sheet.width * scale, sheet.height * scale), Image.Resampling.NEAREST), (0, label_h))
    return preview


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    directions = ["front", "back", "right", "left"]
    sheet = Image.new("RGBA", (FRAME_W * 4, FRAME_H * 4), (0, 0, 0, 0))

    for row, direction in enumerate(directions):
        for col in range(4):
            frame = draw_sprite(direction, col)
            sheet.alpha_composite(frame, (col * FRAME_W, row * FRAME_H))
            frame.save(OUT_DIR / f"blonde_elf_dancer_{direction}_{col + 1}.png")

    sheet_path = OUT_DIR / "blonde_elf_dancer_walk_sheet.png"
    preview_path = OUT_DIR / "blonde_elf_dancer_walk_preview_3x.png"
    sheet.save(sheet_path)
    make_preview(sheet).save(preview_path)
    print(sheet_path)
    print(preview_path)


if __name__ == "__main__":
    main()
