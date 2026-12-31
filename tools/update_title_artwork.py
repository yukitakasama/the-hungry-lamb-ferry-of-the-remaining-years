#!/usr/bin/env python3
"""Prepare the replacement title background and localized logo text."""

from __future__ import annotations

import argparse
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps


BACKGROUND_SIZE = (1920, 1080)
LOGO_TEXT = "余生渡"
LOGO_TEXT_CENTER_X = 400
LOGO_TEXT_CENTER_Y = 390
LOGO_TEXT_SPACING = 58
LOGO_TEXT_SIZE = 44
LOGO_EDIT_REGION = (372, 258, 424, 520)


def prepare_background(source: Path, output: Path) -> None:
    source_image = Image.open(source).convert("RGB")
    fitted = ImageOps.fit(
        source_image,
        BACKGROUND_SIZE,
        method=Image.Resampling.LANCZOS,
        centering=(0.5, 0.5),
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    fitted.save(output, format="PNG", optimize=True)


def _old_text_mask(image: Image.Image) -> np.ndarray:
    pixels = np.asarray(image)
    rgb = pixels[:, :, :3].astype(np.int16)
    alpha = pixels[:, :, 3]
    luminance = rgb.mean(axis=2)
    neutral = rgb.max(axis=2) - rgb.min(axis=2) < 12

    mask = np.zeros((image.height, image.width), dtype=np.uint8)
    left, top, right, bottom = LOGO_EDIT_REGION
    region = (luminance > 125) & neutral & (alpha > 120)
    mask[top:bottom, left:right] = region[top:bottom, left:right].astype(np.uint8) * 255

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    return cv2.dilate(mask, kernel)


def replace_logo_text(source: Path, output: Path, font_path: Path, text: str) -> None:
    if len(text) != 3:
        raise ValueError("Logo replacement text must contain exactly three characters")

    logo = Image.open(source).convert("RGBA")
    pixels = np.asarray(logo).copy()
    rgb = pixels[:, :, :3]
    mask = _old_text_mask(logo)

    # Inpaint only the old white calligraphy inside the black brush plaque.
    pixels[:, :, :3] = cv2.inpaint(
        np.ascontiguousarray(rgb),
        mask,
        inpaintRadius=5,
        flags=cv2.INPAINT_TELEA,
    )
    edited = Image.fromarray(pixels, mode="RGBA")
    draw = ImageDraw.Draw(edited)
    font = ImageFont.truetype(str(font_path), LOGO_TEXT_SIZE)

    for index, character in enumerate(text):
        center_y = LOGO_TEXT_CENTER_Y + (
            index - (len(text) - 1) / 2
        ) * LOGO_TEXT_SPACING
        box = font.getbbox(character)
        draw_x = round(LOGO_TEXT_CENTER_X - (box[0] + box[2]) / 2)
        draw_y = round(center_y - (box[1] + box[3]) / 2)
        draw.text(
            (draw_x, draw_y),
            character,
            font=font,
            fill=(248, 248, 246, 255),
        )

    output.parent.mkdir(parents=True, exist_ok=True)
    edited.save(output, format="PNG", optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--background-source", required=True, type=Path)
    parser.add_argument("--background-output", required=True, type=Path)
    parser.add_argument("--logo-source", required=True, type=Path)
    parser.add_argument("--logo-output", required=True, type=Path)
    parser.add_argument("--logo-font", required=True, type=Path)
    parser.add_argument("--logo-text", default=LOGO_TEXT)
    args = parser.parse_args()

    prepare_background(args.background_source, args.background_output)
    replace_logo_text(
        args.logo_source,
        args.logo_output,
        args.logo_font,
        args.logo_text,
    )
    background_size = Image.open(args.background_output).size
    logo_size = Image.open(args.logo_output).size
    print(
        f"wrote {args.background_output} ({background_size[0]}x{background_size[1]}), "
        f"{args.logo_output} ({logo_size[0]}x{logo_size[1]}, text={args.logo_text})"
    )


if __name__ == "__main__":
    main()
