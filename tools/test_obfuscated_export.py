#!/usr/bin/env python3
"""Obfuscate game and regression scripts together, then run all regressions."""

from __future__ import annotations

import datetime as dt
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from build_hardened_apk import (  # noqa: E402
    android_environment,
    apply_preset_overrides,
    default_android_sdk,
    default_jdk,
    ensure_security_material,
    parse_preset,
    read_gdmaim_source_map,
)


def godot_console() -> str:
    wrapper = shutil.which("godot")
    if not wrapper:
        raise RuntimeError("godot is not on PATH")
    candidate = Path(wrapper).with_name("Godot_v4.7.2-stable_win64_console.exe")
    return str(candidate if candidate.is_file() else wrapper)


def run_checked(
    command: list[str],
    *,
    env: dict[str, str] | None = None,
    timeout: int | None = None,
    label: str,
) -> subprocess.CompletedProcess[str]:
    process = subprocess.Popen(
        command,
        cwd=ROOT,
        env=env,
        text=True,
        encoding="utf-8",
        errors="replace",
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        subprocess.run(
            ["taskkill", "/PID", str(process.pid), "/T", "/F"],
            capture_output=True,
            check=False,
        )
        stdout, stderr = process.communicate()
        raise RuntimeError(f"{label} timed out after {timeout}s:\n{stdout}\n{stderr}")
    result = subprocess.CompletedProcess(command, process.returncode, stdout, stderr)
    if result.returncode != 0:
        raise RuntimeError(
            f"{label} failed ({result.returncode}):\n{result.stdout}\n{result.stderr}"
        )
    return result


def copy_project(source: Path, target: Path, *, include_tests: bool) -> None:
    def ignore(directory: str, names: list[str]) -> set[str]:
        skipped = {".godot", ".gdmaim"}
        return {name for name in names if name in skipped}

    shutil.copytree(source, target, ignore=ignore)
    shutil.copytree(
        source / ".gdmaim",
        target / ".gdmaim",
        ignore=lambda _directory, names: {
            name for name in names if name in {"source_maps", "cache", "backup"}
        },
    )
    if include_tests:
        tests_dir = target / "tests"
        tests_dir.mkdir(exist_ok=True)
        for test in sorted((ROOT / "tools").glob("test_*.gd")):
            shutil.copy2(test, tests_dir / test.name)


def materialize(stage: Path, source_map: dict) -> int:
    materialized = 0
    for section in ("scripts", "resources"):
        for res_path, record in source_map.get(section, {}).items():
            relative = res_path.removeprefix("res://")
            target = stage / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(record["export_code"], encoding="utf-8", newline="\n")
            materialized += 1
    return materialized


def main() -> int:
    stamp = dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    workspace = ROOT / "tmp" / f"gdmaim-regression-{stamp}"
    source_project = workspace / "source"
    stage = workspace / "materialized"
    export_apk = workspace / "obfuscation-smoke.apk"
    workspace.mkdir(parents=True)
    copy_project(ROOT / "project", source_project, include_tests=True)

    preset_path = source_project / "export_presets.cfg"
    preset_options = parse_preset(preset_path)
    template_setting = os.environ.get("APK_TEMPLATE_RELEASE", "").strip() or preset_options.get(
        "custom_template/release", ""
    ).strip()
    keystore_setting = os.environ.get("APK_KEYSTORE_PATH", "").strip() or preset_options.get(
        "keystore/release", ""
    ).strip()
    keystore_password = os.environ.get("APK_KEYSTORE_PASSWORD", "").strip() or preset_options.get(
        "keystore/release_password", ""
    ).strip()
    preset_overrides: dict[str, str] = {}
    if template_setting:
        preset_overrides["custom_template/release"] = Path(template_setting).as_posix()
    if keystore_setting:
        preset_overrides["keystore/release"] = Path(keystore_setting).as_posix()
        if keystore_password:
            preset_overrides["keystore/release_password"] = keystore_password
    if preset_overrides:
        preset_path.write_text(
            apply_preset_overrides(
                preset_path.read_text(encoding="utf-8"),
                preset_overrides,
            ),
            encoding="utf-8",
            newline="\n",
        )

    key, _magic = ensure_security_material(ROOT / ".export_tools")
    env = android_environment(
        default_android_sdk(),
        default_jdk(),
        key,
        ROOT / ".export_tools",
    )
    env["GODOT_SCRIPT_ENCRYPTION_KEY"] = key
    godot = godot_console()

    run_checked(
        [godot, "--headless", "--editor", "--path", str(source_project), "--quit"],
        env=env,
        timeout=180,
        label="obfuscation smoke import",
    )
    run_checked(
        [
            godot,
            "--headless",
            "--path",
            str(source_project),
            "--export-release",
            "Android",
            str(export_apk),
        ],
        env=env,
        timeout=180,
        label="obfuscation smoke export",
    )

    source_map_path, source_map = read_gdmaim_source_map(source_project)
    script_count = len(source_map.get("scripts", {}))
    test_count = sum(
        1
        for path in source_map.get("scripts", {})
        if path.startswith("res://tests/test_") and path.endswith(".gd")
    )
    expected_tests = len(list((ROOT / "tools").glob("test_*.gd")))
    expected_scripts = 13 + expected_tests
    if script_count != expected_scripts or test_count != expected_tests:
        raise RuntimeError(
            f"expected 13 game scripts + {expected_tests} tests, got scripts={script_count} tests={test_count}"
        )

    copy_project(source_project, stage, include_tests=False)
    materialized = materialize(stage, source_map)
    export_apk.unlink(missing_ok=True)
    run_checked(
        [godot, "--headless", "--editor", "--path", str(stage), "--quit"],
        env=env,
        timeout=180,
        label="obfuscated project import",
    )

    tests = sorted((ROOT / "tools").glob("test_*.gd"))
    failures: list[dict[str, object]] = []
    for test in tests:
        try:
            result = run_checked(
                [
                    godot,
                    "--headless",
                    "--path",
                    str(stage),
                    "--script",
                    f"res://tests/{test.name}",
                ],
                env=env,
                timeout=90,
                label=test.name,
            )
        except RuntimeError as error:
            failures.append({"test": test.name, "error": str(error)[-3000:]})
    summary = {
        "source_map": str(source_map_path),
        "stage": str(stage),
        "scripts_obfuscated": script_count,
        "test_scripts_obfuscated": test_count,
        "materialized_files": materialized,
        "tests": len(tests),
        "passed": len(tests) - len(failures),
        "failed": failures,
    }
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
