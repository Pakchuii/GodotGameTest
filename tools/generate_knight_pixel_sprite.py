from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "assets" / "player"
FRAME = 32


PALETTE = {
    "outline": (31, 35, 46, 255),
    "outline_soft": (54, 59, 77, 255),
    "steel_dark": (92, 103, 122, 255),
    "steel": (150, 164, 184, 255),
    "steel_light": (220, 228, 238, 255),
    "face": (245, 183, 126, 255),
    "face_shadow": (207, 123, 86, 255),
    "blue_dark": (25, 64, 145, 255),
    "blue": (45, 105, 220, 255),
    "blue_light": (91, 158, 246, 255),
    "gold": (242, 178, 58, 255),
    "leather": (99, 63, 45, 255),
    "boot": (54, 43, 45, 255),
    "shadow": (0, 0, 0, 55),
}


def rect(draw, x, y, w, h, color):
    draw.rectangle((x, y, x + w - 1, y + h - 1), fill=PALETTE[color])


def px(draw, x, y, color):
    draw.point((x, y), fill=PALETTE[color])


def draw_knight(frame_index, action):
    img = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if action == "idle":
        bob = [0, -1, 0, 1][frame_index]
        cape_sway = [0, 1, 0, -1][frame_index]
        arm_swing = [0, 0, 1, 0][frame_index]
        leg_lift = 0
        front_leg = 0
    else:
        bob = [0, -1, 0, -1][frame_index]
        cape_sway = [1, 0, -1, 0][frame_index]
        arm_swing = [1, 0, -1, 0][frame_index]
        leg_lift = [0, 1, 0, 1][frame_index]
        front_leg = [1, 0, -1, 0][frame_index]

    y = bob

    # Small grounding shadow, translucent so the frame still has transparent corners.
    d.ellipse((9, 28, 23, 31), fill=PALETTE["shadow"])

    # Cape behind the body, offset per frame for simple animation.
    rect(d, 7 + cape_sway, 12 + y, 4, 11, "outline")
    rect(d, 8 + cape_sway, 13 + y, 4, 12, "blue_dark")
    rect(d, 9 + cape_sway, 14 + y, 4, 10, "blue")
    rect(d, 9 + cape_sway, 15 + y, 1, 4, "blue_light")
    px(d, 11 + cape_sway, 25 + y, "blue_dark")

    # Feet and legs.
    left_x = 12 - max(front_leg, 0)
    right_x = 18 + max(front_leg, 0)
    rect(d, left_x, 24 + y - (leg_lift if front_leg > 0 else 0), 4, 4, "outline")
    rect(d, left_x + 1, 24 + y - (leg_lift if front_leg > 0 else 0), 3, 3, "boot")
    rect(d, right_x, 24 + y - (leg_lift if front_leg < 0 else 0), 4, 4, "outline")
    rect(d, right_x, 24 + y - (leg_lift if front_leg < 0 else 0), 3, 3, "boot")

    # Body armor.
    rect(d, 11, 15 + y, 11, 9, "outline")
    rect(d, 12, 15 + y, 9, 8, "steel_dark")
    rect(d, 13, 16 + y, 7, 6, "steel")
    rect(d, 14, 16 + y, 2, 5, "steel_light")
    rect(d, 12, 22 + y, 9, 2, "leather")
    rect(d, 15, 22 + y, 3, 2, "gold")

    # Arms and tiny sword hilt.
    rect(d, 9, 16 + y + arm_swing, 3, 7, "outline")
    rect(d, 10, 17 + y + arm_swing, 2, 5, "steel")
    rect(d, 21, 16 + y - arm_swing, 3, 7, "outline")
    rect(d, 21, 17 + y - arm_swing, 2, 5, "steel")
    rect(d, 23, 20 + y - arm_swing, 3, 2, "gold")
    rect(d, 25, 18 + y - arm_swing, 1, 5, "steel_light")

    # Oversized chibi helmet and face.
    rect(d, 9, 5 + y, 14, 10, "outline")
    rect(d, 10, 4 + y, 12, 3, "outline")
    rect(d, 10, 6 + y, 12, 8, "steel")
    rect(d, 11, 5 + y, 9, 2, "steel_light")
    rect(d, 11, 10 + y, 10, 4, "face")
    rect(d, 11, 13 + y, 10, 1, "face_shadow")
    rect(d, 12, 9 + y, 8, 2, "outline_soft")
    rect(d, 13, 10 + y, 2, 1, "steel_light")
    rect(d, 17, 10 + y, 2, 1, "steel_light")

    # Helmet crest and cheek plates.
    rect(d, 14, 2 + y, 4, 3, "blue_dark")
    rect(d, 15, 1 + y, 2, 3, "blue_light")
    rect(d, 8, 9 + y, 2, 5, "outline")
    rect(d, 22, 9 + y, 2, 5, "outline")
    rect(d, 9, 10 + y, 1, 3, "steel_dark")
    rect(d, 22, 10 + y, 1, 3, "steel_dark")

    # A few hand-placed pixels soften the silhouette without losing pixel style.
    px(d, 8 + cape_sway, 24 + y, "blue_dark")
    px(d, 21, 6 + y, "steel_light")
    px(d, 10, 14 + y, "outline")
    px(d, 21, 14 + y, "outline")

    return img


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    sheet = Image.new("RGBA", (FRAME * 4, FRAME * 2), (0, 0, 0, 0))
    actions = ["idle", "walk"]

    for row, action in enumerate(actions):
        for col in range(4):
            frame = draw_knight(col, action)
            sheet.alpha_composite(frame, (col * FRAME, row * FRAME))
            frame.save(OUT_DIR / f"knight_chibi_blue_cape_{action}_{col + 1}.png")

    sheet_path = OUT_DIR / "knight_chibi_blue_cape_sheet.png"
    preview_path = OUT_DIR / "knight_chibi_blue_cape_preview_4x.png"
    sheet.save(sheet_path)
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.Resampling.NEAREST).save(preview_path)

    print(sheet_path)
    print(preview_path)


if __name__ == "__main__":
    main()
