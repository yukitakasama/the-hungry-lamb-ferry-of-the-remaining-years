#!/usr/bin/env python3
"""Build Godot chapter data for the first prologue VN pass.

The latest Markdown script supplies dialogue and visual assignments. Finished
artwork from 饿殍余生渡_成品图_20261230.zip is preferred when it provides the
same asset, including a transparent item variant for overlays.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import zipfile
from dataclasses import dataclass
from pathlib import Path

WORKSPACE_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = Path("序章.txt")
DEFAULT_ASSET_ROOT = WORKSPACE_ROOT / "哀鸿素材" / "哀鸿：城破十日记 全图片"

@dataclass(frozen=True)
class Asset:
    kind: str
    path: str
    note: str
    visibility: str = ""

@dataclass(frozen=True)
class Shot:
    shot_id: str
    title: str
    start: int
    end: int
    transition: str
    visuals: tuple[Asset, ...]
    sprites: tuple[Asset, ...] = ()
    cues: tuple[tuple[int, str], ...] = ()

DEFAULT_PROJECT_ROOT = Path("project")
DEFAULT_OUTPUT_DIR = DEFAULT_PROJECT_ROOT / "assets/ui/story/prologue"
DEFAULT_SCRIPT = Path("序章_演出脚本_初稿.md")
DEFAULT_FINISHED_ZIP = Path("饿殍余生渡_成品图_20261230.zip")
FINISHED_ZIP_ROOT = "饿殍余生渡_成品图/"
FINISHED_PREFIX = "成品图zip/"
FINAL_RESOURCE_BASE = "res://assets/ui/story/prologue/assets"
LINE_RANGE_RE = re.compile(r"L(\d+)(?:-L?(\d+))?")
SPEAKER_RE = re.compile(r"^([^：:（）()]{1,8})[:：]\s*(.*)$")
SHOT_HEADING_RE = re.compile(r"^### (S\d{2})｜(.+)$", re.MULTILINE)
SHOT_RANGE_RE = re.compile(r"- 原文范围：`序章\.txt` L(\d+)-L(\d+)")
TRANSITION_RE = re.compile(r"^- 转场：(.+)$", re.MULTILINE)
VISUAL_BULLET_RE = re.compile(
    r"^\s{2}- `(CG|背景|物品)` `([^`]+)`(?:：(.+))?$"
)
SPRITE_BULLET_RE = re.compile(r"^\s{2}- `([^`]+)`(?:：(.+))?$")
GAME_CONTENT_END_LINE = 310
GAME_CONTENT_END_RAW_TEXT = "（她小声应了，紧绷的肩背这才稍稍松下来。）"


@dataclass(frozen=True)
class ScriptDocument:
    shots: tuple[Shot, ...]
    dialogue_by_shot: dict[str, tuple[str, ...]]


@dataclass(frozen=True)
class CopySource:
    display_path: str
    source_path: Path | None
    zip_path: Path | None
    zip_member: str


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--script", type=Path, default=DEFAULT_SCRIPT)
    parser.add_argument("--asset-root", type=Path, default=DEFAULT_ASSET_ROOT)
    parser.add_argument("--finished-zip", type=Path, default=DEFAULT_FINISHED_ZIP)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_OUTPUT_DIR)
    parser.add_argument(
        "--preserve-unused-assets",
        action="store_true",
        help="保留素材目录中当前章节未引用的既有 PNG",
    )
    parser.add_argument("--check", action="store_true")
    return parser.parse_args()


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def note_range(item: Asset, shot_start: int, shot_end: int) -> tuple[int, int] | None:
    match = LINE_RANGE_RE.search(item.note)
    if match is None:
        return None
    start = max(shot_start, int(match.group(1)))
    end = int(match.group(2) or match.group(1))
    return start, min(shot_end, max(start, end))


def parse_speaker(line: str) -> tuple[str, str]:
    match = SPEAKER_RE.match(line)
    if match is None:
        return "", line
    return match.group(1).strip(), match.group(2)


def format_display_text(speaker: str, message: str) -> str:
    if speaker:
        if message.startswith("「") and message.endswith("」"):
            return message
        return f"「{message}」"
    if len(message) >= 2 and message.startswith("（") and message.endswith("）"):
        return message[1:-1]
    return message


def parse_script_document(script_text: str) -> ScriptDocument:
    headings = list(SHOT_HEADING_RE.finditer(script_text))
    if not headings:
        raise ValueError("演出脚本中没有找到镜头标题")

    shots: list[Shot] = []
    dialogue_by_shot: dict[str, tuple[str, ...]] = {}
    for index, heading in enumerate(headings):
        section_end = headings[index + 1].start() if index + 1 < len(headings) else len(script_text)
        section = script_text[heading.start():section_end]
        shot_id = heading.group(1)
        title = heading.group(2).strip()
        range_match = SHOT_RANGE_RE.search(section)
        if range_match is None:
            raise ValueError(f"{shot_id} 缺少原文范围")
        start, end = (int(value) for value in range_match.groups())
        transition_match = TRANSITION_RE.search(section)
        transition = transition_match.group(1).strip() if transition_match else ""

        visuals: list[Asset] = []
        sprites: list[Asset] = []
        dialogue: list[str] = []
        block: str | None = None
        for raw_line in section.splitlines():
            if raw_line.startswith("- 画面分配："):
                block = "visual"
                continue
            if raw_line.startswith("- 立绘与表情："):
                block = "sprite"
                continue
            if raw_line.startswith("- ") or raw_line.startswith("#### "):
                block = None

            if block == "visual":
                match = VISUAL_BULLET_RE.match(raw_line)
                if match is not None:
                    kind, path, note = match.groups()
                    visuals.append(Asset(kind, path, (note or "").strip()))
            elif block == "sprite":
                match = SPRITE_BULLET_RE.match(raw_line)
                if match is not None:
                    path, note = match.groups()
                    sprites.append(Asset("立绘", path, (note or "").strip()))

            if raw_line.startswith("> "):
                value = raw_line[2:]
                if value.startswith("**【切镜"):
                    continue
                if value.strip():
                    dialogue.append(value)

        shots.append(
            Shot(
                shot_id,
                title,
                start,
                end,
                transition,
                tuple(visuals),
                tuple(sprites),
            )
        )
        dialogue_by_shot[shot_id] = tuple(dialogue)

    return ScriptDocument(tuple(shots), dialogue_by_shot)


def map_script_dialogue(
    document: ScriptDocument,
    source_lines: list[str],
) -> dict[int, str]:
    mapped: dict[int, str] = {}
    for shot in document.shots:
        script_lines = document.dialogue_by_shot.get(shot.shot_id, ())
        source_entries = [
            (line_number, source_lines[line_number - 1])
            for line_number in range(shot.start, shot.end + 1)
            if source_lines[line_number - 1].strip()
        ]
        if len(script_lines) != len(source_entries):
            raise ValueError(
                f"{shot.shot_id} 原文行数不匹配：脚本 {len(script_lines)} 条，"
                f"原文 {len(source_entries)} 条"
            )
        for (line_number, _), script_line in zip(source_entries, script_lines):
            if line_number in mapped:
                raise ValueError(f"原文 L{line_number} 被多个镜头重复引用")
            mapped[line_number] = script_line
    return mapped


def apply_content_cutoff(source_lines: list[str]) -> list[str]:
    if len(source_lines) < GAME_CONTENT_END_LINE:
        raise ValueError(
            f"原文不足 L{GAME_CONTENT_END_LINE}，无法应用游戏内容截止点"
        )
    actual_end_text = source_lines[GAME_CONTENT_END_LINE - 1]
    if actual_end_text != GAME_CONTENT_END_RAW_TEXT:
        raise ValueError(
            "游戏内容截止句校验失败："
            f"L{GAME_CONTENT_END_LINE} 应为 {GAME_CONTENT_END_RAW_TEXT!r}，"
            f"实际为 {actual_end_text!r}"
        )
    return source_lines[:GAME_CONTENT_END_LINE]


def finished_asset(kind: str, relative_path: str) -> Asset:
    return Asset(kind, FINISHED_PREFIX + relative_path, "成品图 zip 映射", "")


def resolve_asset_source(item: Asset, finished_names: set[str]) -> Asset:
    relative_path = item.path
    if item.kind == "物品":
        path = Path(relative_path)
        transparent_path = path.with_name(f"{path.stem}_透明{path.suffix}").as_posix()
        if FINISHED_ZIP_ROOT + transparent_path in finished_names:
            relative_path = transparent_path
    if FINISHED_ZIP_ROOT + relative_path in finished_names:
        return finished_asset(item.kind, relative_path)
    return item


def select_visual(shot: Shot, line_number: int) -> Asset:
    base_visuals = [item for item in shot.visuals if item.kind in {"CG", "背景"}]
    explicit: list[tuple[Asset, tuple[int, int]]] = []
    fallback: Asset | None = None
    for item in base_visuals:
        line_range = note_range(item, shot.start, shot.end)
        if line_range is None:
            if fallback is None:
                fallback = item
            continue
        explicit.append((item, line_range))

    selected: Asset | None = None
    for item, (start, end) in explicit:
        if start <= line_number <= end:
            selected = item
            break
    if selected is None:
        selected = fallback or (base_visuals[0] if base_visuals else None)
    if selected is None:
        raise ValueError(f"{shot.shot_id} L{line_number} 缺少 CG/背景主画面")
    return selected


def select_item(shot: Shot, line_number: int) -> Asset | None:
    for item in shot.visuals:
        if item.kind != "物品":
            continue
        item_range = note_range(item, shot.start, shot.end)
        if item_range is not None and item_range[0] <= line_number <= item_range[1]:
            return item
    return None


def select_sprites(shot: Shot, line_number: int, visual: Asset) -> list[Asset]:
    if visual.kind != "背景":
        return []
    active: list[Asset] = []
    for sprite in shot.sprites:
        sprite_range = note_range(sprite, shot.start, shot.end)
        if sprite_range is None:
            sprite_range = (shot.start, shot.end)
        if sprite_range[0] <= line_number <= sprite_range[1]:
            active.append(sprite)
    active.sort(key=lambda item: 0 if is_hidden_sprite(item.path) else 1)
    return active


def is_hidden_sprite(path: str) -> bool:
    return path.startswith("角色立绘/良/")


def build_plans(
    source_lines: list[str],
    document: ScriptDocument,
    finished_names: set[str],
) -> list[dict]:
    shot_by_line: dict[int, Shot] = {}
    for shot in document.shots:
        for line_number in range(shot.start, shot.end + 1):
            shot_by_line[line_number] = shot
    script_text_by_line = map_script_dialogue(document, source_lines)
    if script_text_by_line.get(GAME_CONTENT_END_LINE) != GAME_CONTENT_END_RAW_TEXT:
        raise ValueError(
            "演出脚本截止句校验失败："
            f"L{GAME_CONTENT_END_LINE} 应为 {GAME_CONTENT_END_RAW_TEXT!r}"
        )

    plans: list[dict] = []
    for line_number, raw_line in enumerate(
        source_lines[:GAME_CONTENT_END_LINE],
        start=1,
    ):
        if not raw_line.strip():
            continue
        if line_number not in script_text_by_line:
            raise ValueError(f"演出脚本缺少原文 L{line_number}")
        shot = shot_by_line[line_number]
        visual = resolve_asset_source(select_visual(shot, line_number), finished_names)
        script_line = script_text_by_line[line_number]
        speaker, raw_message = parse_speaker(script_line)
        message = format_display_text(speaker, raw_message)
        sprites = [
            resolve_asset_source(sprite, finished_names)
            for sprite in select_sprites(shot, line_number, visual)
        ]
        item = select_item(shot, line_number)
        plans.append(
            {
                "line": line_number,
                "shot": shot.shot_id,
                "speaker": speaker,
                "text": message,
                "raw_text": script_line,
                "visual": visual,
                "sprites": sprites,
                "item": (
                    resolve_asset_source(item, finished_names)
                    if item is not None
                    else None
                ),
            }
        )
    return plans


def make_asset_id(index: int) -> str:
    return f"asset_{index:03d}.png"


def read_existing_asset_ids(data_path: Path) -> dict[str, str]:
    if not data_path.is_file():
        return {}
    try:
        payload = json.loads(data_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    existing: dict[str, str] = {}
    for line in payload.get("lines", []):
        candidates = [line.get("visual"), *line.get("sprites", [])]
        if line.get("item") is not None:
            candidates.append(line["item"])
        for candidate in candidates:
            if not isinstance(candidate, dict):
                continue
            source_path = candidate.get("source_path")
            resource_path = candidate.get("resource_path")
            if not source_path or not resource_path:
                continue
            key = (
                FINISHED_PREFIX + source_path
                if candidate.get("source_origin") == "finished_zip"
                else source_path
            )
            existing[key] = Path(resource_path).name
    return existing


def allocate_asset_ids(
    assets: list[Asset],
    existing_asset_ids: dict[str, str],
) -> dict[str, str]:
    asset_ids: dict[str, str] = {}
    reserved_ids = set(existing_asset_ids.values())
    for item in assets:
        existing_id = existing_asset_ids.get(item.path)
        if existing_id:
            asset_ids[item.path] = existing_id

    next_index = 1
    for item in assets:
        if item.path in asset_ids:
            continue
        while make_asset_id(next_index) in reserved_ids:
            next_index += 1
        asset_id = make_asset_id(next_index)
        asset_ids[item.path] = asset_id
        reserved_ids.add(asset_id)
        next_index += 1
    return asset_ids


def build_data(
    source_lines: list[str],
    source_bytes: bytes,
    script_path: Path,
    script_bytes: bytes,
    document: ScriptDocument,
    finished_names: set[str],
    finished_zip: Path,
    existing_asset_ids: dict[str, str],
) -> dict:
    plans = build_plans(source_lines, document, finished_names)
    ordered_assets: dict[str, Asset] = {}
    for plan in plans:
        for item in (
            plan["visual"],
            *plan["sprites"],
            *( [plan["item"]] if plan["item"] is not None else [] ),
        ):
            if item.path not in ordered_assets:
                ordered_assets[item.path] = item
    assets = list(ordered_assets.values())
    visible_assets = [item for item in assets if not is_hidden_sprite(item.path)]
    asset_ids = allocate_asset_ids(assets, existing_asset_ids)

    def render_asset(item: Asset) -> dict:
        source_path = item.path
        resource_path = f"{FINAL_RESOURCE_BASE}/{asset_ids[item.path]}"
        source_origin = "finished_zip" if item.path.startswith(FINISHED_PREFIX) else "asset_root"
        if item.path.startswith(FINISHED_PREFIX):
            source_path = item.path.removeprefix(FINISHED_PREFIX)
        return {
            "kind": item.kind,
            "source_origin": source_origin,
            "source_path": source_path,
            "resource_path": resource_path,
        }

    lines: list[dict] = []
    background_lines = 0
    cg_lines = 0
    item_lines = 0
    sprite_lines = 0
    finished_zip_lines = 0
    for plan in plans:
        visual: Asset = plan["visual"]
        visible_sprites = [
            sprite for sprite in plan["sprites"] if not is_hidden_sprite(sprite.path)
        ]
        if visual.kind == "CG":
            cg_lines += 1
        else:
            background_lines += 1
        if plan["item"] is not None:
            item_lines += 1
        if visible_sprites:
            sprite_lines += 1
        if visual.path.startswith(FINISHED_PREFIX) or (
            plan["item"] is not None and plan["item"].path.startswith(FINISHED_PREFIX)
        ):
            finished_zip_lines += 1
        lines.append(
            {
                "line": plan["line"],
                "shot": plan["shot"],
                "speaker": plan["speaker"],
                "text": plan["text"],
                "raw_text": plan["raw_text"],
                "visual": render_asset(visual),
                "sprites": [
                    {
                        **render_asset(sprite),
                        "character": (
                            "良" if "角色立绘/良/" in sprite.path else "满穗"
                        ),
                    }
                    for sprite in visible_sprites
                ],
                "item": render_asset(plan["item"]) if plan["item"] is not None else None,
            }
        )

    data = {
        "version": 3,
        "source": script_path.as_posix(),
        "source_sha256": hashlib.sha256(script_bytes).hexdigest(),
        "line_source": DEFAULT_SOURCE.as_posix(),
        "line_source_sha256": hashlib.sha256(source_bytes).hexdigest(),
        "content_end_line": GAME_CONTENT_END_LINE,
        "content_end_raw_text": GAME_CONTENT_END_RAW_TEXT,
        "finished_zip": finished_zip.name,
        "finished_zip_sha256": sha256_file(finished_zip),
        "line_count": len(lines),
        "shot_count": len({line["shot"] for line in lines}),
        "asset_count": len(visible_assets),
        "finished_zip_asset_count": sum(
            1 for item in visible_assets if item.path.startswith(FINISHED_PREFIX)
        ),
        "stats": {
            "background_lines": background_lines,
            "cg_lines": cg_lines,
            "sprite_lines": sprite_lines,
            "item_lines": item_lines,
            "finished_zip_lines": finished_zip_lines,
        },
        "lines": lines,
    }
    return data


def main() -> int:
    args = parse_args()
    raw_source_bytes = args.source.read_bytes()
    normalized_source = (
        raw_source_bytes.decode("utf-8-sig")
        .replace("\r\n", "\n")
        .replace("\r", "\n")
    )
    source_bytes = normalized_source.encode("utf-8")
    source_lines = normalized_source.splitlines()
    raw_script_bytes = args.script.read_bytes()
    normalized_script = (
        raw_script_bytes.decode("utf-8-sig")
        .replace("\r\n", "\n")
        .replace("\r", "\n")
    )
    script_bytes = normalized_script.encode("utf-8")
    asset_root = args.asset_root.resolve()
    finished_zip = args.finished_zip.resolve()
    output_dir = args.output_dir.resolve()
    data_path = output_dir / "chapter.json"
    if not finished_zip.is_file():
        print(f"ERROR: 成品图压缩包不存在：{finished_zip}")
        return 1

    with zipfile.ZipFile(finished_zip) as archive:
        archive_names = set(archive.namelist())
    try:
        apply_content_cutoff(source_lines)
        document = parse_script_document(normalized_script)
        existing_asset_ids = read_existing_asset_ids(data_path)
        data = build_data(
            source_lines,
            source_bytes,
            args.script,
            script_bytes,
            document,
            archive_names,
            finished_zip,
            existing_asset_ids,
        )
    except ValueError as error:
        print(f"ERROR: {error}")
        return 1
    rendered = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    # Rebuild copy records from the generated chapter so sparse asset IDs remain
    # stable after an excluded sprite is removed.
    copies: list[tuple[CopySource, Path]] = []
    seen_targets: set[str] = set()
    for line in data["lines"]:
        candidates = [line["visual"], *line["sprites"]]
        if line["item"] is not None:
            candidates.append(line["item"])
        for candidate in candidates:
            target_name = Path(candidate["resource_path"]).name
            if target_name in seen_targets:
                continue
            seen_targets.add(target_name)
            source_path = candidate["source_path"]
            target = output_dir / "assets" / target_name
            if candidate["source_origin"] == "finished_zip":
                copies.append(
                    (
                        CopySource(
                            FINISHED_PREFIX + source_path,
                            None,
                            finished_zip,
                            FINISHED_ZIP_ROOT + source_path,
                        ),
                        target,
                    )
                )
            else:
                source = asset_root / Path(source_path)
                copies.append((CopySource(source_path, source, None, ""), target))

    errors: list[str] = []
    with zipfile.ZipFile(finished_zip) as archive:
        archive_names = set(archive.namelist())
        for source, _ in copies:
            if source.source_path is not None and not source.source_path.is_file():
                errors.append(f"素材不存在：{source.source_path}")
            if source.zip_member and source.zip_member not in archive_names:
                errors.append(f"成品图 zip 条目不存在：{source.zip_member}")

        if args.check:
            if not data_path.is_file():
                errors.append(f"章节数据不存在：{data_path}")
            elif data_path.read_text(encoding="utf-8") != rendered:
                errors.append("chapter.json 与当前脚本生成结果不一致")
            for source, target in copies:
                if not target.is_file():
                    errors.append(f"工程素材缺失：{target}")
                elif source.source_path is not None:
                    if (
                        target.stat().st_size != source.source_path.stat().st_size
                        or sha256_file(target) != sha256_file(source.source_path)
                    ):
                        errors.append(f"工程素材与素材根不一致：{target}")
                elif source.zip_path is not None:
                    expected = archive.read(source.zip_member)
                    if (
                        target.stat().st_size != len(expected)
                        or sha256_file(target) != sha256_bytes(expected)
                    ):
                        errors.append(f"工程素材与成品图 zip 不一致：{target}")
        elif not errors:
            output_dir.mkdir(parents=True, exist_ok=True)
            assets_dir = output_dir / "assets"
            assets_dir.mkdir(parents=True, exist_ok=True)
            expected_targets = {target.name for _, target in copies}
            if not args.preserve_unused_assets:
                for stale in assets_dir.glob("asset_*.png"):
                    if stale.name not in expected_targets:
                        stale.unlink()
            for source, target in copies:
                target.parent.mkdir(parents=True, exist_ok=True)
                if source.source_path is not None:
                    shutil.copy2(source.source_path, target)
                elif source.zip_path is not None:
                    target.write_bytes(archive.read(source.zip_member))
            data_path.write_text(rendered, encoding="utf-8", newline="\n")

    stats = data["stats"]
    print(
        "shots={shot_count} lines={line_count} assets={asset_count} "
        "finished_assets={finished_zip_asset_count} "
        "background_lines={background_lines} cg_lines={cg_lines} "
        "sprite_lines={sprite_lines} item_lines={item_lines} "
        "finished_zip_lines={finished_zip_lines} end_line={content_end_line} "
        "script={source}".format(
            **data, **stats
        )
    )
    print(f"chapter={data_path}")
    if data_path.is_file():
        print(f"chapter_bytes={data_path.stat().st_size}")
        print(f"chapter_sha256={sha256_file(data_path)}")
    if errors:
        for error in errors:
            print(f"ERROR: {error}")
        return 1
    print("validation=PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
