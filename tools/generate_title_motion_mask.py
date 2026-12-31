#!/usr/bin/env python3
"""Generate the character-flow mask for the seaside title background CG.

Mask channels:
  R: foreground family (woman, child and man holding hands)
  G: distant harbor, shoreline and sea for slow background drift
  B: hair, ribbons, sleeves, hems and other wind-sensitive regions
  A: head and upper-body protection for the three foreground figures
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


SIZE = (1920, 1080)


def draw_ellipses(
    draw: ImageDraw.ImageDraw, ellipses: list[tuple[int, int, int, int]]
) -> None:
    for box in ellipses:
        draw.ellipse(box, fill=255)


def draw_strokes(
    draw: ImageDraw.ImageDraw,
    strokes: list[tuple[list[tuple[int, int]], int]],
) -> None:
    for points, width in strokes:
        draw.line(points, fill=255, width=width, joint="curve")
        radius = width // 2
        for x, y in (points[0], points[-1]):
            draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)


def make_foreground_mask() -> Image.Image:
    image = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(image)

    # Woman on the left: head, long hair, robe and outstretched sleeve.
    draw_ellipses(
        draw,
        [
            (545, 145, 760, 385),
            (500, 330, 840, 790),
            (360, 500, 895, 1115),
            (605, 470, 885, 790),
        ],
    )

    # Child in the center: head, trailing hair, robe and both raised sleeves.
    draw_ellipses(
        draw,
        [
            (850, 355, 1025, 565),
            (730, 485, 1085, 1115),
            (700, 540, 900, 785),
            (965, 500, 1170, 790),
        ],
    )

    # Man on the right: head, broad cloak, robe and left sleeve.
    draw_ellipses(
        draw,
        [
            (1190, 20, 1495, 340),
            (1070, 190, 1715, 760),
            (1135, 550, 1655, 1125),
            (1030, 480, 1265, 790),
        ],
    )

    return image.filter(ImageFilter.GaussianBlur(30))


def make_memory_mask() -> Image.Image:
    image = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(image)

    # Quay, fishing boats and their rigging on the left.
    draw_ellipses(
        draw,
        [
            (-80, 180, 500, 580),
            (0, 390, 460, 720),
            (150, 300, 590, 620),
        ],
    )

    # Distant shoreline, sunlit water and horizon on both sides.
    draw_ellipses(
        draw,
        [
            (500, 240, 1040, 510),
            (1110, 360, 1990, 740),
            (250, 520, 1080, 820),
        ],
    )

    return image.filter(ImageFilter.GaussianBlur(32))


def make_wind_mask() -> Image.Image:
    image = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(image)

    # Woman on the left: loose hair ends, waist ribbons and wide sleeves.
    draw_ellipses(
        draw,
        [
            (535, 205, 710, 450),
            (390, 365, 730, 675),
            (250, 600, 720, 1040),
            (310, 870, 850, 1125),
        ],
    )

    # Child: bow, long hair, fluttering sash and layered sleeves.
    draw_ellipses(
        draw,
        [
            (850, 390, 1005, 620),
            (725, 470, 1045, 865),
            (745, 780, 1120, 1120),
            (650, 500, 825, 700),
        ],
    )

    # Man on the right: tied hair, cloak tails, torn hem and trouser folds.
    draw_ellipses(
        draw,
        [
            (1210, 95, 1475, 350),
            (1370, 270, 1785, 740),
            (1150, 565, 1710, 1110),
            (1020, 520, 1220, 790),
        ],
    )

    return image.filter(ImageFilter.GaussianBlur(24))


def make_face_protection_mask() -> Image.Image:
    image = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(image)
    draw_ellipses(
        draw,
        [
            (535, 145, 760, 520),
            (835, 355, 1030, 650),
            (1200, 30, 1490, 430),
        ],
    )
    return image.filter(ImageFilter.GaussianBlur(18))


def compose_mask() -> Image.Image:
    red = make_foreground_mask()
    green = make_memory_mask()
    blue = make_wind_mask()
    alpha = make_face_protection_mask()
    return Image.merge("RGBA", (red, green, blue, alpha))


def make_preview(background_path: Path, mask: Image.Image) -> Image.Image:
    background = Image.open(background_path).convert("RGB")
    if background.size != SIZE:
        background = background.resize(SIZE, Image.Resampling.LANCZOS)
    tint = Image.new("RGB", SIZE, (0, 0, 0))
    tint.paste((255, 64, 64), mask=mask.getchannel("R"))
    green = Image.new("RGB", SIZE, (0, 0, 0))
    green.paste((64, 255, 160), mask=mask.getchannel("G"))
    blue = Image.new("RGB", SIZE, (0, 0, 0))
    blue.paste((80, 150, 255), mask=mask.getchannel("B"))
    overlay = Image.blend(tint, green, 0.5)
    overlay = Image.blend(overlay, blue, 0.28)
    return Image.blend(background, Image.blend(background, overlay, 0.55), 1.0)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--background", type=Path)
    parser.add_argument("--preview", type=Path)
    args = parser.parse_args()

    mask = compose_mask()
    args.out.parent.mkdir(parents=True, exist_ok=True)
    mask.save(args.out)
    if args.preview:
        if not args.background:
            raise SystemExit("--preview requires --background")
        args.preview.parent.mkdir(parents=True, exist_ok=True)
        make_preview(args.background, mask).save(args.preview)

    channels = {
        "foreground": mask.getchannel("R").histogram(),
        "memory": mask.getchannel("G").histogram(),
        "wind": mask.getchannel("B").histogram(),
        "face_protection": mask.getchannel("A").histogram(),
    }
    summary = ", ".join(
        f"{name}={sum(hist[8:]):,}px" for name, hist in channels.items()
    )
    print(f"wrote {args.out} ({mask.width}x{mask.height}); weighted coverage {summary}")


if __name__ == "__main__":
    main()
