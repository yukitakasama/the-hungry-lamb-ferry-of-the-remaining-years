#!/usr/bin/env python3
"""Build the hardened Godot 4.7.2 Android APK used by this project."""

from __future__ import annotations

import argparse
import configparser
import datetime as dt
import gzip
import hashlib
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from patch_hardened_apk import inspect_index, patch_sparse_index, sign_and_verify  # noqa: E402


def run_checked(
    command: list[str],
    *,
    cwd: Path | None = None,
    env: dict[str, str] | None = None,
    capture: bool = False,
    label: str | None = None,
) -> subprocess.CompletedProcess[str]:
    result = subprocess.run(
        command,
        cwd=cwd,
        env=env,
        text=True,
        encoding="utf-8",
        errors="replace",
        capture_output=capture,
        check=False,
    )
    if result.returncode != 0:
        output = ((result.stdout or "") + (result.stderr or "")).strip()
        raise RuntimeError(f"{label or command[0]} failed ({result.returncode}):\n{output}")
    return result


def windows_command(executable: str) -> list[str]:
    if os.name == "nt" and Path(executable).suffix.lower() in {".bat", ".cmd"}:
        return ["cmd", "/c", executable]
    return [executable]


def parse_preset(path: Path) -> dict[str, str]:
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.read(path, encoding="utf-8")
    options = {}
    for section in parser.sections():
        if section.endswith(".options"):
            for key, value in parser.items(section):
                options[key] = value.strip().strip('"')
    return options

def default_toolchain_path(env_names: tuple[str, ...], fallback_name: str) -> Path:
    for name in env_names:
        value = os.environ.get(name, "").strip()
        if value:
            return Path(value)
    return ROOT / ".export_tools" / fallback_name

def default_android_sdk() -> Path:
    return default_toolchain_path(("ANDROID_SDK_ROOT", "ANDROID_HOME"), "android-sdk")

def default_jdk() -> Path:
    return default_toolchain_path(("JAVA_HOME",), "jdk")

def apply_preset_overrides(text: str, overrides: dict[str, str]) -> str:
    """Return export_presets.cfg text with option values replaced inside the first preset options block."""
    lines = text.splitlines()
    in_options = False
    found: set[str] = set()
    for index, line in enumerate(lines):
        stripped = line.strip()
        if stripped == "[preset.0.options]":
            in_options = True
            continue
        if in_options and stripped.startswith("[") and stripped.endswith("]"):
            break
        if not in_options:
            continue
        for key, value in overrides.items():
            if line.startswith(f"{key}="):
                normalized = str(value).replace("\\", "/").replace('"', '\\"')
                lines[index] = f'{key}="{normalized}"'
                found.add(key)
    missing = sorted(set(overrides) - found)
    if missing:
        raise RuntimeError(f"export_presets.cfg missing option(s): {', '.join(missing)}")
    return "\n".join(lines) + "\n"

def with_preset_overrides(path: Path, overrides: dict[str, str]):
    """Context manager that temporarily applies export preset overrides."""
    class _PresetOverride:
        def __enter__(self) -> None:
            self.original = path.read_text(encoding="utf-8")
            path.write_text(
                apply_preset_overrides(self.original, overrides),
                encoding="utf-8",
                newline="\n",
            )

        def __exit__(self, exc_type, exc, tb) -> None:
            path.write_text(self.original, encoding="utf-8", newline="\n")

    return _PresetOverride()


def ensure_security_material(config_dir: Path) -> tuple[str, str]:
    key_path = config_dir / "pck.key"
    config_path = config_dir / "apk_security.json"
    if key_path.exists():
        key = key_path.read_text(encoding="ascii").strip().lower()
    else:
        key = secrets.token_hex(32)
        key_path.write_text(key + "\n", encoding="ascii")
    if len(key) != 64 or not re.fullmatch(r"[0-9a-f]{64}", key):
        raise RuntimeError("invalid .export_tools/pck.key")

    alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    if config_path.exists():
        config = json.loads(config_path.read_text(encoding="utf-8"))
        magic = str(config["magic"])
    else:
        magic = "".join(secrets.choice(alphabet) for _ in range(4))
        config_path.write_text(
            json.dumps(
                {"magic": magic, "godot_version": "4.7.2-stable"},
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )
    if len(magic) != 4 or not magic.isascii() or not magic.isalnum():
        raise RuntimeError("invalid security magic")
    return key, magic


def android_environment(sdk: Path, jdk: Path, key: str, config_dir: Path) -> dict[str, str]:
    env = os.environ.copy()
    temp_dir = config_dir / "tmp"
    gradle_dir = config_dir / "gradle"
    temp_dir.mkdir(parents=True, exist_ok=True)
    gradle_dir.mkdir(parents=True, exist_ok=True)
    env.update(
        {
            "ANDROID_HOME": str(sdk),
            "ANDROID_SDK_ROOT": str(sdk),
            "ANDROID_NDK_ROOT": str(sdk / "ndk" / "29.0.14206865"),
            "JAVA_HOME": str(jdk),
            "GRADLE_USER_HOME": str(gradle_dir),
            "TEMP": str(temp_dir),
            "TMP": str(temp_dir),
            "_JAVA_OPTIONS": f"-Djava.io.tmpdir={temp_dir.as_posix()}",
            "SCRIPT_AES256_ENCRYPTION_KEY": key,
        }
    )
    env["PATH"] = os.pathsep.join(
        [
            str(jdk / "bin"),
            str(sdk / "cmdline-tools" / "latest" / "bin"),
            str(sdk / "platform-tools"),
            env.get("PATH", ""),
        ]
    )
    return env


def build_template(
    source: Path,
    template_output: Path,
    key: str,
    magic: str,
    sdk: Path,
    jdk: Path,
    config_dir: Path,
    jobs: int,
) -> None:
    run_checked(
        [
            sys.executable,
            str(SCRIPT_DIR / "harden_godot_source.py"),
            "--source-root",
            str(source),
            "--key-file",
            str(config_dir / "pck.key"),
            "--magic",
            magic,
        ],
        capture=True,
        label="Godot source hardening",
    )
    env = android_environment(sdk, jdk, key, config_dir)
    scons = shutil.which("scons", path=env["PATH"])
    if not scons:
        raise RuntimeError("SCons is not installed or not on PATH")
    run_checked(
        [
            scons,
            "-C",
            str(source),
            "platform=android",
            "target=template_release",
            "arch=arm64",
            "generate_apk=yes",
            "debug_symbols=no",
            "optimize=speed",
            "lto=none",
            f"-j{jobs}",
        ],
        env=env,
        label="Android custom template build",
    )
    built = source / "bin" / "android_release.apk"
    if not built.is_file():
        raise RuntimeError(f"custom template was not produced: {built}")
    template_output.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(built, template_output)


def read_gdmaim_source_map(project: Path) -> tuple[Path, dict]:
    maps = sorted(
        (project / ".gdmaim" / "source_maps").glob("*.gd.map"),
        key=lambda item: item.stat().st_mtime,
        reverse=True,
    )
    if not maps:
        raise RuntimeError("GDMaim source map was not produced")
    source_map_path = maps[0]
    raw = source_map_path.read_bytes()
    if not raw:
        raise RuntimeError("GDMaim source map is empty")
    mode = raw[0]
    if mode in (1, 3):
        if len(raw) < 9:
            raise RuntimeError("truncated compressed GDMaim source map")
        size = int.from_bytes(raw[1:9], "little")
        payload = gzip.decompress(raw[9 : 9 + size])
    elif mode == 255:
        payload = raw[1:]
    else:
        raise RuntimeError(f"unknown GDMaim source map mode: {mode}")
    return source_map_path, json.loads(payload.decode("utf-8"))


def verify_gdmaim(project: Path) -> dict[str, object]:
    source_map_path, source_map = read_gdmaim_source_map(project)
    project_scripts = sorted(
        str(path.relative_to(project)).replace("\\", "/")
        for path in (project / "scripts").rglob("*.gd")
    )
    map_scripts = {
        key.removeprefix("res://"): value
        for key, value in source_map.get("scripts", {}).items()
    }
    missing = [path for path in project_scripts if path not in map_scripts]
    if missing:
        raise RuntimeError(f"GDMaim source map is missing scripts: {missing}")
    changed = sum(
        1
        for path in project_scripts
        if map_scripts[path].get("source_code") != map_scripts[path].get("export_code")
    )
    if changed != len(project_scripts):
        raise RuntimeError(
            f"expected {len(project_scripts)} obfuscated scripts, found {changed}"
        )

    ignore_file = project / "addons" / "gdmaim" / "user" / "ignore_tokens.txt"
    ignored_tokens = [
        line.strip()
        for line in ignore_file.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    ]
    source_symbols = source_map.get("symbols", {}).get("source", {})
    renamed_ignored = [
        token
        for token in ignored_tokens
        if source_symbols.get(token, token) != token
    ]
    if renamed_ignored:
        raise RuntimeError(
            "GDMaim renamed runtime-resolved identifiers: " + ", ".join(renamed_ignored)
        )
    return {
        "source_map": str(source_map_path),
        "scripts": len(project_scripts),
        "obfuscated_scripts": changed,
        "preserved_tokens": len(ignored_tokens),
    }


def verify_key_not_embedded(apk: Path, key_hex: str) -> bool:
    key = bytes.fromhex(key_hex)
    with zipfile.ZipFile(apk, "r") as zf:
        name = next(
            (
                item
                for item in zf.namelist()
                if item.startswith("lib/arm64-v8a/") and item.endswith("libgodot_android.so")
            ),
            None,
        )
        if name is None:
            raise RuntimeError("libgodot_android.so is missing from APK")
        data = zf.read(name)
    if key in data:
        raise RuntimeError("contiguous PCK encryption key found in libgodot_android.so")
    return True


def verify_apk_metadata(
    apk: Path,
    aapt2: Path,
    apksigner: Path,
    env: dict[str, str],
) -> dict[str, str]:
    badging = run_checked(
        [str(aapt2), "dump", "badging", str(apk)],
        env=env,
        capture=True,
        label="aapt2 badging",
    ).stdout
    label_match = re.search(r"application-label:'([^']+)'", badging)
    package_match = re.search(r"package: name='([^']+)'", badging)
    if not label_match or label_match.group(1) != "饿殍：余生渡":
        raise RuntimeError("APK application-label is not '饿殍：余生渡'")
    if not package_match or package_match.group(1) != "com.liangsuixianshixing":
        raise RuntimeError("APK package name changed")

    signature = run_checked(
        windows_command(str(apksigner)) + ["verify", "--verbose", str(apk)],
        env=env,
        capture=True,
        label="apksigner verify",
    )
    signature_text = (signature.stdout or "") + (signature.stderr or "")
    if "Verifies" not in signature_text:
        raise RuntimeError("apksigner did not report successful verification")
    return {"label": label_match.group(1), "package": package_match.group(1)}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot-source", type=Path, default=ROOT / "tmp" / "godot-4.7.2-stable")
    parser.add_argument("--godot-editor", default="godot")
    parser.add_argument(
        "--android-sdk",
        type=Path,
        default=default_android_sdk(),
        help="Android SDK path (default: $ANDROID_SDK_ROOT, $ANDROID_HOME, or .export_tools/android-sdk)",
    )
    parser.add_argument(
        "--jdk",
        type=Path,
        default=default_jdk(),
        help="JDK path (default: $JAVA_HOME or .export_tools/jdk)",
    )
    parser.add_argument("--keystore", type=Path, default=None)
    parser.add_argument("--keystore-user", default=None)
    parser.add_argument("--jobs", type=int, default=os.cpu_count() or 8)
    parser.add_argument("--skip-template-build", action="store_true")
    parser.add_argument("--skip-import", action="store_true")
    args = parser.parse_args()

    project = ROOT / "project"
    build_dir = ROOT / "build"
    config_dir = ROOT / ".export_tools"
    template = config_dir / "custom_templates" / "android_release.apk"
    build_dir.mkdir(exist_ok=True)
    config_dir.mkdir(exist_ok=True)

    key, magic = ensure_security_material(config_dir)
    if not args.skip_template_build:
        build_template(
            args.godot_source.resolve(),
            template,
            key,
            magic,
            args.android_sdk,
            args.jdk,
            config_dir,
            args.jobs,
        )
    if not template.is_file():
        raise RuntimeError(
            f"custom template missing: {template}; run without --skip-template-build"
        )

    godot = shutil.which(args.godot_editor)
    if not godot:
        raise RuntimeError(f"Godot editor not found: {args.godot_editor}")
    env = android_environment(args.android_sdk, args.jdk, key, config_dir)
    env["GODOT_SCRIPT_ENCRYPTION_KEY"] = key

    if not args.skip_import:
        run_checked(
            windows_command(godot)
            + ["--headless", "--editor", "--path", str(project), "--quit"],
            env=env,
            label="Godot plugin import",
        )

    preset_path = project / "export_presets.cfg"
    options = parse_preset(preset_path)
    version = options.get("version/name", "0.1.0")
    alias = args.keystore_user or options.get("keystore/release_user", "liangsui-release")
    keystore_setting = str(args.keystore) if args.keystore else options.get("keystore/release", "").strip()
    if not keystore_setting:
        raise RuntimeError(
            "release keystore not configured: pass --keystore or set keystore/release in export_presets.cfg"
        )
    keystore = Path(keystore_setting)
    if not keystore.is_file():
        raise RuntimeError(f"release keystore not found: {keystore}")
    password = os.environ.get("APK_KEYSTORE_PASSWORD", "").strip() or options.get(
        "keystore/release_password", ""
    ).strip()
    if not password:
        raise RuntimeError(
            "release keystore password missing: set APK_KEYSTORE_PASSWORD (do not commit passwords)"
        )

    stamp = dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    candidate = build_dir / f"hardened_candidate_{stamp}.apk"
    final_apk = build_dir / f"饿殍：余生渡_{version}_{stamp}_signed_release.apk"
    try:
        with with_preset_overrides(
            preset_path,
            {
                "custom_template/release": template.as_posix(),
                "keystore/release": keystore.as_posix(),
                "keystore/release_user": alias,
                "keystore/release_password": password,
            },
        ):
            run_checked(
                windows_command(godot)
                + [
                    "--headless",
                    "--path",
                    str(project),
                    "--export-release",
                    "Android",
                    str(candidate),
                ],
                env=env,
                label="Godot Android export",
            )
        if not candidate.is_file():
            raise RuntimeError("Godot export did not produce an APK")

        gdmaim = verify_gdmaim(project)
        if gdmaim["scripts"] != gdmaim["obfuscated_scripts"]:
            raise RuntimeError("not every project script was obfuscated by GDMaim")

        patch_sparse_index(candidate, candidate.with_suffix(".magic.apk"), magic.encode("ascii"))
        os.replace(candidate.with_suffix(".magic.apk"), candidate)

        tool_dir = args.android_sdk / "build-tools" / "36.1.0"
        sign_env = env.copy()
        sign_env["APK_KEYSTORE_PASSWORD"] = password
        sign_info = sign_and_verify(
            candidate,
            zipalign=tool_dir / "zipalign.exe",
            apksigner=tool_dir / "apksigner.bat",
            keystore=keystore,
            alias=alias,
            password_env="APK_KEYSTORE_PASSWORD",
            env=sign_env,
        )

        index_info = inspect_index(candidate, magic.encode("ascii"), bytes.fromhex(key))
        key_absent = verify_key_not_embedded(candidate, key)
        metadata = verify_apk_metadata(
            candidate,
            tool_dir / "aapt2.exe",
            tool_dir / "apksigner.bat",
            env,
        )
        os.replace(candidate, final_apk)

        latest_map = Path(gdmaim["source_map"])
        shutil.copy2(latest_map, build_dir / f"source_map_{stamp}.gd.map")
        digest = hashlib.sha256(final_apk.read_bytes()).hexdigest()
        summary = {
            "apk": str(final_apk),
            "bytes": final_apk.stat().st_size,
            "sha256": digest,
            "version": version,
            "magic": magic,
            "gdmaim": gdmaim,
            "encrypted_index": index_info,
            "key_absent_from_native_library": key_absent,
            "zipaligned": True,
            "signed": "Verifies" in sign_info["apksigner"],
            "label": metadata["label"],
            "package": metadata["package"],
        }
        print(json.dumps(summary, ensure_ascii=False, indent=2))
        return 0
    finally:
        try:
            candidate.unlink()
        except FileNotFoundError:
            pass
        try:
            candidate.with_suffix(".magic.apk").unlink()
        except FileNotFoundError:
            pass


if __name__ == "__main__":
    raise SystemExit(main())
