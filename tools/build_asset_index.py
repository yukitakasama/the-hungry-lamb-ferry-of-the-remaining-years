#!/usr/bin/env python3
"""Build the relative-path asset index for 饿殍：余生渡.

The repository is code-only: game assets and story content are not distributed
under the MIT license. This script scans a local workspace that already has the
private assets placed at their expected relative paths, and regenerates:

  - ASSET_INDEX.md
  - docs/assets.manifest.json

All output paths are relative to the repository root so the index works on any
machine. Run from the repository root:
    python tools/build_asset_index.py
"""

from __future__ import annotations

import hashlib
import json
import re
import wave
from pathlib import Path
from typing import Any

try:
    from PIL import Image
except ImportError:  # pragma: no cover - Pillow is optional for dimensions
    Image = None

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "project"
MANIFEST_PATH = ROOT / "docs" / "assets.manifest.json"
INDEX_PATH = ROOT / "ASSET_INDEX.md"

ASSET_EXTENSIONS = {
    ".png": "image",
    ".jpg": "image",
    ".jpeg": "image",
    ".wav": "audio",
    ".ogg": "audio",
    ".mp3": "audio",
    ".otf": "font",
    ".ttf": "font",
    ".ogv": "video",
    ".webm": "video",
    ".mp4": "video",
    ".json": "data",
}

PURPOSE_BY_DIR = {
    "assets/ui/title": "标题主界面素材",
    "assets/ui/continue": "“继续旅途”界面素材",
    "assets/ui/exit_confirmation": "退出确认弹窗素材",
    "assets/ui/extra": "“驻足回想”界面素材",
    "assets/ui/settings": "系统设置页素材",
    "assets/ui/settings/fonts": "设置页/面板字体",
    "assets/ui/story/dialog": "序章对白舞台素材",
    "assets/ui/story/fonts": "序章对白字体",
    "assets/ui/story/intro": "序章入场演出素材",
    "assets/ui/story/movie": "旧版影片资源（当前章节不使用）",
    "assets/ui/story/panels/backlog": "历史记录面板素材",
    "assets/ui/story/panels/plotmap": "剧情导图面板素材",
    "assets/ui/story/panels/saveload": "存读档面板素材",
    "assets/ui/story/prologue/assets": "序章章节画面素材",
}

PURPOSE_OVERRIDES = {
    "project/icon.png": "应用图标（project.godot / Android launcher icon）",
    "project/assets/ui/title/title_bg.png": "标题主界面背景（Shader 动效底图）",
    "project/assets/ui/title/title_logo.png": "标题 Logo",
    "project/assets/ui/title/title_characters.png": "标题人物前景素材",
    "project/assets/ui/title/title_motion_mask.png": "标题人物流动 RGBA 四通道遮罩",
    "project/assets/ui/title/title_bgm.wav": "标题 BGM（循环播放，受设置页 BGM 音量控制）",
    "project/assets/ui/title/press_enter.wav": "原版按键反馈声 enter（SE 总线）",
    "project/assets/ui/title/press_exit.wav": "原版按键反馈声 exit（SE 总线）",
    "project/assets/ui/title/click.wav": "原版按键反馈声 click（SE 总线）",
    "project/assets/ui/title/hover.wav": "原版按键反馈声 hover（SE 总线）",
    "project/assets/ui/continue/continue_reference.png": "图 3 去黑边 1920×1080 还原参考底图（场景必需资源）",
    "project/assets/ui/continue/continue_background_clean.png": "“继续旅途”界面背景",
    "project/assets/ui/extra/extra_reference.png": "图 4 去黑边 1920×1080 还原参考底图（场景必需资源）",
    "project/assets/ui/extra/music_1.wav": "“驻足回想”乐曲鉴赏 BGM 1",
    "project/assets/ui/extra/music_2.wav": "“驻足回想”乐曲鉴赏 BGM 2",
    "project/assets/ui/extra/music_3.wav": "“驻足回想”乐曲鉴赏 BGM 3",
    "project/assets/ui/story/intro/intro_character.jpg": "序章入场斜切人物画幅底图",
    "project/assets/ui/story/intro/MaShanZheng-Regular.ttf": "序章题签字体（Ma Shan Zheng）",
    "project/assets/ui/story/intro/OFL-MaShanZheng.txt": "Ma Shan Zheng 字体 OFL 许可文本（保留在仓库）",
    "project/assets/ui/story/prologue/chapter.json": "序章运行数据：299 句剧情文本、镜头、素材引用与校验哈希（由 tools/build_prologue_vn_data.py 生成）",
    "project/assets/ui/story/fonts/source_han_serif_cn_bold.otf": "序章角色名/旁白加粗字体",
    "project/assets/ui/story/fonts/source_han_serif_cn_regular.otf": "历史记录/面板正文字体",
    "project/assets/ui/settings/fonts/source_han_serif_cn_bold.otf": "设置页加粗字体",
    "project/assets/ui/settings/fonts/source_han_serif_sc_semibold.otf": "设置页/存读档界面 SemiBold 字体",
    "project/assets/ui/story/dialog/dialog_waitingicon.png": "句末动态麦穗（复用等待图标素材）",
    "project/assets/ui/story/panels/backlog/history_char_liang_sample.png": "历史记录示例条目素材（当前仅作为原版面板资源保留）",
}

PRIVATE_INPUTS = [
    ("序章.txt", "原始序章文本（构建 chapter.json 的行号来源，私有内容）"),
    ("序章_演出脚本_初稿.md", "最新版演出脚本（chapter.json 的镜头/对白/画面调度来源，私有内容）"),
    ("饿殍余生渡_成品图_20261230.zip", "2026-12-30 成品图压缩包（构建 chapter.json 时优先采用的成品素材包）"),
    ("哀鸿素材/哀鸿：城破十日记 全图片", "私有素材根目录（placeholder/选定素材来源；开发机本地文件，不随仓库分发）"),
    ("序章_补图清单_v1.md", "旧版补图清单（仅本地参考）"),
    ("序章_夜谈补图清单_v2.md", "夜谈补图清单（仅本地参考）"),
]

CODE_FILE_SUFFIXES = {".gd", ".tscn", ".godot", ".tres", ".cfg", ".gdshader"}


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="replace")


def collect_runtime_references() -> dict[str, list[str]]:
    """Map res://asset paths to code files that reference them."""
    references: dict[str, set[str]] = {}
    patterns = [
        *sorted((PROJECT / "scenes").glob("*.tscn")),
        *sorted((PROJECT / "scripts" / "ui").glob("*.gd")),
        PROJECT / "project.godot",
        PROJECT / "default_bus_layout.tres",
    ]
    res_pattern = re.compile(r"res://(assets/[^\"'\s)]+)")

    for source in patterns:
        if not source.is_file():
            continue
        rel_source = source.relative_to(ROOT).as_posix()
        text = read_text(source)
        for match in res_pattern.finditer(text):
            target = "project/" + match.group(1)
            references.setdefault(target, set()).add(rel_source)
        # Dynamic dialog button texture names in story_screen.gd
        if source.name == "story_screen.gd":
            for action in ("flowchart", "load", "save", "automode", "skipmode", "history", "sys", "closemenu"):
                for state in ("normal", "click", "confirm"):
                    target = f"project/assets/ui/story/dialog/dialog_menu_button_{action}_{state}.png"
                    references.setdefault(target, set()).add(rel_source)

    # Chapter data is loaded by the story screen and asserted by tests.
    chapter = "project/assets/ui/story/prologue/chapter.json"
    references.setdefault(chapter, set()).add("project/scripts/ui/story_screen.gd")

    # Icon is declared in project.godot and referenced by export presets.
    references.setdefault("project/icon.png", set()).add("project/project.godot")
    return {path: sorted(sources) for path, sources in references.items()}


def chapter_asset_sources() -> dict[str, dict[str, Any]]:
    chapter_path = PROJECT / "assets/ui/story/prologue/chapter.json"
    if not chapter_path.is_file():
        return {}
    try:
        data = json.loads(read_text(chapter_path))
    except (OSError, json.JSONDecodeError):
        return {}
    usage: dict[str, dict[str, Any]] = {}
    for line in data.get("lines", []):
        entries: list[tuple[str, dict[str, Any]]] = []
        visual = line.get("visual")
        if isinstance(visual, dict):
            entries.append(("画面", visual))
        for sprite in line.get("sprites") or []:
            if isinstance(sprite, dict):
                entries.append(("立绘", sprite))
        item = line.get("item")
        if isinstance(item, dict):
            entries.append(("物品", item))
        for kind_label, entry in entries:
            resource_path = entry.get("resource_path")
            if not resource_path:
                continue
            target = "project/" + str(resource_path).removeprefix("res://")
            info = usage.setdefault(
                target,
                {
                    "kinds": set(),
                    "source_paths": set(),
                    "source_origin": str(entry.get("source_origin", "")),
                    "lines": [],
                },
            )
            info["kinds"].add(kind_label)
            if entry.get("source_path"):
                info["source_paths"].add(str(entry["source_path"]))
            info["lines"].append(int(line.get("line", 0)))
    for info in usage.values():
        info["kinds"] = sorted(info["kinds"])
        info["source_paths"] = sorted(info["source_paths"])
        info["lines"] = sorted(set(info["lines"]))
    return usage


def category_for(rel: str) -> str:
    if rel == "project/icon.png":
        return "应用图标"
    if rel == "project/assets/ui/story/prologue/chapter.json":
        return "剧情运行数据"
    path = rel.removeprefix("project/")
    parent = Path(path).parent.as_posix()
    return PURPOSE_BY_DIR.get(parent, parent)


def describe(rel: str, chapter_info: dict[str, Any] | None) -> str:
    if rel in PURPOSE_OVERRIDES:
        base = PURPOSE_OVERRIDES[rel]
    elif chapter_info is not None:
        kinds = "/".join(chapter_info.get("kinds", []))
        sources = "；".join(chapter_info.get("source_paths", []))
        lines = chapter_info.get("lines", [])
        line_span = f"L{lines[0]}-L{lines[-1]}" if lines else ""
        base = f"序章{kinds}素材；来源 `{sources}`；使用 {len(lines)} 句（{line_span}）"
    elif rel.endswith("/chapter.json"):
        base = "剧情运行数据"
    elif rel.startswith("project/assets/ui/") and "/prologue/assets/" in rel:
        base = "序章章节画面素材（当前章节未直接引用，保留的既有素材）"
    else:
        category = category_for(rel)
        filename = Path(rel).name
        base = f"{category}：{filename}"
    return base


def metadata_for(path: Path) -> dict[str, Any]:
    result: dict[str, Any] = {
        "bytes": path.stat().st_size,
        "sha256": sha256_file(path),
    }
    suffix = path.suffix.lower()
    if suffix in {".png", ".jpg", ".jpeg"} and Image is not None:
        try:
            with Image.open(path) as image:
                result["width"], result["height"] = image.size
                result["mode"] = image.mode
        except Exception:
            pass
    elif suffix == ".wav":
        try:
            with wave.open(str(path), "rb") as sound:
                result["sample_rate"] = sound.getframerate()
                result["channels"] = sound.getnchannels()
                result["bits"] = sound.getsampwidth() * 8
                result["duration_seconds"] = round(
                    sound.getnframes() / float(sound.getframerate()), 3
                )
        except Exception:
            pass
    return result


def kind_for(path: Path) -> str:
    suffix = path.suffix.lower()
    if suffix == ".json" and path.name == "chapter.json":
        return "data"
    return ASSET_EXTENSIONS.get(suffix, "file")


def specs_for(item: dict[str, Any]) -> str:
    width = item.get("width")
    height = item.get("height")
    if width and height:
        bits = [f"{width}×{height}"]
        if item.get("mode"):
            bits.append(str(item["mode"]))
        return " ".join(bits)
    duration = item.get("duration_seconds")
    if duration is not None:
        return f"{duration:.3f}s {item.get('sample_rate', '')}Hz {item.get('channels', '')}ch {item.get('bits', '')}bit".strip()
    if item.get("kind") == "font":
        return "font"
    if item.get("kind") == "data":
        return "json"
    return item.get("kind", "")


def build_manifest() -> dict[str, Any]:
    references = collect_runtime_references()
    chapter_info = chapter_asset_sources()
    entries: list[dict[str, Any]] = []

    candidate_paths: list[Path] = []
    assets_root = PROJECT / "assets/ui"
    if assets_root.is_dir():
        candidate_paths.extend(sorted(p for p in assets_root.rglob("*") if p.is_file()))
    icon = PROJECT / "icon.png"
    if icon.is_file():
        candidate_paths.append(icon)

    for path in candidate_paths:
        rel = path.relative_to(ROOT).as_posix()
        suffix = path.suffix.lower()
        if suffix == ".json" and path.name != "chapter.json":
            # Legacy movie metadata/other non-game json under assets; keep out of runtime index.
            continue
        if suffix not in ASSET_EXTENSIONS and not (suffix == ".txt" and path.name == "OFL-MaShanZheng.txt"):
            continue
        # License text stays in git; not an asset file to restore.
        if path.name == "OFL-MaShanZheng.txt":
            continue
        if rel in references:
            status = "required"
        elif rel.startswith("project/assets/ui/story/movie/"):
            status = "legacy"
        else:
            status = "optional"
        info = metadata_for(path)
        info.update(
            {
                "path": rel,
                "kind": kind_for(path),
                "category": category_for(rel),
                "status": status,
                "purpose": describe(rel, chapter_info.get(rel)),
            }
        )
        if rel in references:
            info["used_by"] = references[rel]
        if rel in chapter_info:
            info["source_origin"] = chapter_info[rel]["source_origin"]
            info["source_paths"] = chapter_info[rel]["source_paths"]
            info["chapter_lines"] = chapter_info[rel]["lines"]
        entries.append(info)

    # Sort by category then path for stable output.
    entries.sort(key=lambda item: (item["category"], item["path"]))

    private_inputs: list[dict[str, Any]] = []
    for rel, note in PRIVATE_INPUTS:
        path = ROOT / rel
        record: dict[str, Any] = {"path": rel, "note": note, "present": path.exists()}
        if path.is_file():
            record.update(metadata_for(path))
            record["type"] = "file"
        elif path.is_dir():
            record["type"] = "directory"
            files = [p for p in path.rglob("*") if p.is_file()]
            record["file_count"] = len(files)
            record["bytes"] = sum(p.stat().st_size for p in files)
        else:
            record["type"] = "missing"
        private_inputs.append(record)

    return {
        "schema_version": 1,
        "project": "饿殍：余生渡",
        "paths_are_relative_to": "repository root",
        "license_scope": "素材与游戏剧情内容不在 MIT 许可范围内，不随仓库分发；本清单仅用于本地协作时定位与校验素材。",
        "required_asset_count": sum(1 for e in entries if e["status"] == "required"),
        "assets": entries,
        "private_content_inputs": private_inputs,
    }


def md_escape(value: Any) -> str:
    return str(value).replace("|", "\\|").replace("\n", " ")


def render_index(manifest: dict[str, Any]) -> str:
    assets = manifest["assets"]
    required = [a for a in assets if a["status"] == "required"]
    optional = [a for a in assets if a["status"] == "optional"]
    legacy = [a for a in assets if a["status"] == "legacy"]

    lines: list[str] = []
    lines.append("# 素材索引（ASSET_INDEX）")
    lines.append("")
    lines.append("本仓库以 **MIT** 许可开源的是源码、场景、Shader、工具与测试；**所有素材文件与游戏剧情内容不随仓库分发，也不在 MIT 许可范围内**。")
    lines.append("本文件及其机器可读版本 `docs/assets.manifest.json` 用**仓库根目录相对路径**列出运行与协作所需的本地素材，方便协作者和 AI agent 在不同机器上定位、补齐与校验。")
    lines.append("")
    lines.append("## 使用方式")
    lines.append("")
    lines.append("1. 在仓库根目录下按下方相对路径放入本地私有素材；目录结构与路径必须一致。")
    lines.append("2. 运行 `python tools/verify_assets.py` 校验所有必需素材的存在性、字节数与 SHA-256。")
    lines.append("3. 素材文件已被 `.gitignore` 排除；**不要**使用 `git add -f` 把素材、剧情文本、导入缓存或构建产物提交到仓库。")
    lines.append("4. 替换或新增素材后，在具备本地完整素材的机器上运行 `python tools/build_asset_index.py` 重新生成本索引与清单。")
    lines.append("5. 需要生成 `chapter.json` 时，运行 `python tools/build_prologue_vn_data.py --check` 或重新生成；其私有输入见“私有内容输入”。")
    lines.append("")
    lines.append("## 汇总")
    lines.append("")
    lines.append(f"- 必需运行素材：`{len(required)}` 个（含 `chapter.json` 与应用图标）")
    lines.append(f"- 可选/未引用本地素材：`{len(optional)}` 个")
    lines.append(f"- 历史遗留素材：`{len(legacy)}` 个")
    lines.append(f"- 机器可读清单：`docs/assets.manifest.json`（完整 SHA-256、引用文件、来源映射）")
    lines.append("")
    lines.append("## 必需运行素材（相对仓库根目录）")
    lines.append("")

    categories: list[str] = []
    for item in required:
        if item["category"] not in categories:
            categories.append(item["category"])

    for category in categories:
        group = [item for item in required if item["category"] == category]
        lines.append(f"### {category}")
        lines.append("")
        lines.append("| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |")
        lines.append("|---|---|---:|---|---|")
        for item in group:
            purpose = md_escape(item["purpose"])
            if item.get("used_by"):
                purpose += "；引用：" + ", ".join(f"`{u}`" for u in item["used_by"])
            lines.append(
                "| `{}` | {} | {} | `{}` | {} |".format(
                    item["path"],
                    md_escape(specs_for(item)),
                    item["bytes"],
                    item["sha256"][:12],
                    purpose,
                )
            )
        lines.append("")

    lines.append("## 可选 / 未引用本地素材")
    lines.append("")
    lines.append("下列文件存在于完整本地素材包中，但当前代码与运行章节未直接引用；可用于还原/扩展界面。")
    lines.append("")
    if optional:
        for item in optional:
            lines.append(f"- `{item['path']}`（{specs_for(item)}，{item['bytes']} 字节）— {md_escape(item['purpose'])}")
    else:
        lines.append("- 无")
    lines.append("")

    if legacy:
        lines.append("## 历史遗留素材（当前版本不使用）")
        lines.append("")
        for item in legacy:
            lines.append(f"- `{item['path']}`（{specs_for(item)}，{item['bytes']} 字节）— {md_escape(item['purpose'])}")
        lines.append("")

    lines.append("## 私有内容输入（不在仓库内）")
    lines.append("")
    lines.append("以下文件/目录位于仓库工作区之外或仅保留在本机（被 `.gitignore` 排除），用于重建 `chapter.json` 与准备章节素材。位置同样以仓库根目录为基准。")
    lines.append("")
    lines.append("| 相对路径 | 类型 | 大小 / 数量 | SHA-256 | 说明 |")
    lines.append("|---|---|---|---|---|")
    for item in manifest["private_content_inputs"]:
        if item.get("type") == "file":
            size = str(item.get("bytes", ""))
            digest = f"`{item['sha256']}`" if item.get("sha256") else ""
        elif item.get("type") == "directory":
            size = f"{item.get('file_count', 0)} 个文件 / {item.get('bytes', 0)} 字节"
            digest = "（目录不计算）"
        else:
            size = "缺失"
            digest = ""
        lines.append(
            f"| `{item['path']}` | {item.get('type', '')} | {size} | {digest} | {md_escape(item['note'])} |"
        )
    lines.append("")

    lines.append("## 不在此索引范围内的文件")
    lines.append("")
    lines.append("- `project/assets/ui/**/*.gdshader`、`project/assets/ui/title/title_motion.gdshader`：Shader 属于源码，随仓库开源。")
    lines.append("- `project/assets/ui/story/intro/OFL-MaShanZheng.txt`：字体许可文本（字体文件不随仓库分发）；该许可文本随仓库保留以履行署名/许可说明。")
    lines.append("- `project/addons/gdmaim/`：第三方 MIT 插件及其原生组件，保留在其自身许可下；见 `THIRD_PARTY.md`。")
    lines.append("- `.import` / `.uid` 等 Godot 本地导入缓存：不提交，补齐素材后由 Godot 编辑器自动重建。")
    lines.append("")
    lines.append("## 许可边界")
    lines.append("")
    lines.append("- 代码（`project/scripts/`、`project/scenes/`、Shader、`tools/` 等）：MIT，见 `LICENSE`。")
    lines.append("- 素材（图像、音频、字体、视频）、剧情文本、`chapter.json` 与其他游戏原版素材：**不适用 MIT**，版权归原权利人；不得因本仓库公开而视为授权再分发。")
    lines.append("- 本地补齐素材前，请确认你拥有对应素材的合法使用权。")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    manifest = build_manifest()
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    INDEX_PATH.write_text(render_index(manifest), encoding="utf-8", newline="\n")
    print(
        "asset index generated: "
        f"{len(manifest['assets'])} entries, "
        f"{manifest['required_asset_count']} required -> "
        f"{INDEX_PATH.relative_to(ROOT).as_posix()}, {MANIFEST_PATH.relative_to(ROOT).as_posix()}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
