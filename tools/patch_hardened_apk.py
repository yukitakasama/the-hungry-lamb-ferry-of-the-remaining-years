#!/usr/bin/env python3
"""Patch the Godot 4.7 sparse index magic, align, re-sign, and verify an APK."""

from __future__ import annotations

import argparse
import copy
import hashlib
import os
import struct
import subprocess
import tempfile
import zipfile
from pathlib import Path


def run(
    command: list[str],
    *,
    env: dict[str, str] | None = None,
    capture: bool = False,
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        command,
        check=False,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=env,
        capture_output=capture,
    )


def require_ok(result: subprocess.CompletedProcess[str], label: str) -> str:
    if result.returncode != 0:
        output = (result.stdout or "") + (result.stderr or "")
        raise RuntimeError(f"{label} failed ({result.returncode}):\n{output.strip()}")
    return ((result.stdout or "") + (result.stderr or "")).strip()


def patch_sparse_index(source: Path, target: Path, magic: bytes) -> dict[str, object]:
    patched_entries: list[str] = []
    asset_entries: list[str] = []

    with zipfile.ZipFile(source, "r") as zin, zipfile.ZipFile(
        target, "w", compression=zipfile.ZIP_DEFLATED, allowZip64=True
    ) as zout:
        for info in zin.infolist():
            data = zin.read(info.filename)
            if info.filename.endswith("assets.sparsepck"):
                if len(data) < 72:
                    raise RuntimeError(f"sparse index is too short: {info.filename}")
                if data[:4] != b"GDPC":
                    raise RuntimeError(
                        f"unexpected sparse index magic in {info.filename}: {data[:4]!r}"
                    )
                data = magic + data[4:]
                patched_entries.append(info.filename)
            elif info.filename.startswith("assets/"):
                asset_entries.append(info.filename)

            out_info = copy.copy(info)
            zout.writestr(out_info, data, compress_type=info.compress_type)

    if len(patched_entries) != 1:
        raise RuntimeError(
            f"expected exactly one sparse index, found {len(patched_entries)}"
        )
    return {
        "sparse_index": patched_entries[0],
        "magic": magic.decode("ascii"),
        "asset_entry_count": len(asset_entries),
    }


def apksigner_command(signer: Path, args: list[str]) -> list[str]:
    if os.name == "nt" and signer.suffix.lower() in {".bat", ".cmd"}:
        return ["cmd", "/c", str(signer), *args]
    return [str(signer), *args]


def sign_and_verify(
    apk: Path,
    *,
    zipalign: Path,
    apksigner: Path,
    keystore: Path,
    alias: str,
    password_env: str,
    env: dict[str, str] | None = None,
) -> dict[str, str]:
    active_env = env if env is not None else os.environ
    if password_env not in active_env or not active_env[password_env]:
        raise RuntimeError(f"missing keystore password environment variable: {password_env}")

    temp_dir = apk.parent
    aligned = Path(tempfile.mktemp(prefix=f".{apk.stem}.aligned.", suffix=".apk", dir=temp_dir))
    signed = Path(tempfile.mktemp(prefix=f".{apk.stem}.signed.", suffix=".apk", dir=temp_dir))
    try:
        align_result = run(
            [str(zipalign), "-f", "-p", "4", str(apk), str(aligned)],
            env=active_env,
            capture=True,
        )
        require_ok(align_result, "zipalign")

        sign_result = run(
            apksigner_command(
                apksigner,
                [
                    "sign",
                    "--ks",
                    str(keystore),
                    "--ks-key-alias",
                    alias,
                    "--ks-pass",
                    f"env:{password_env}",
                    "--out",
                    str(signed),
                    str(aligned),
                ],
            ),
            env=active_env,
            capture=True,
        )
        require_ok(sign_result, "apksigner sign")
        os.replace(signed, apk)

        verify_align = require_ok(
            run([str(zipalign), "-c", "-p", "4", str(apk)], env=active_env, capture=True),
            "zipalign verify",
        )
        verify_sign = require_ok(
            run(
                apksigner_command(apksigner, ["verify", "--verbose", "--print-certs", str(apk)]),
                env=active_env,
                capture=True,
            ),
            "apksigner verify",
        )
        return {
            "zipalign": verify_align or "verified",
            "apksigner": verify_sign,
        }
    finally:
        for path in (aligned, signed):
            try:
                path.unlink()
            except FileNotFoundError:
                pass


def decrypt_sparse_index(data: bytes, key: bytes) -> dict[str, object]:
    try:
        from cryptography.hazmat.decrepit.ciphers.modes import CFB
    except ImportError:
        from cryptography.hazmat.primitives.ciphers.modes import CFB
    from cryptography.hazmat.primitives.ciphers import Cipher, algorithms

    file_count = struct.unpack_from("<I", data, 104)[0]
    offset = 108
    expected_md5 = data[offset : offset + 16]
    offset += 16
    length = struct.unpack_from("<Q", data, offset)[0]
    offset += 8
    iv = data[offset : offset + 16]
    offset += 16
    padded_length = (length + 15) // 16 * 16
    ciphertext = data[offset : offset + padded_length]
    if len(ciphertext) != padded_length:
        raise RuntimeError("encrypted sparse index is truncated")
    decryptor = Cipher(algorithms.AES(key), CFB(iv)).decryptor()
    plaintext = decryptor.update(ciphertext)[:length]
    if hashlib.md5(plaintext).digest() != expected_md5:
        raise RuntimeError("encrypted sparse index MD5 mismatch")

    position = 0
    encrypted_count = 0
    for _ in range(file_count):
        string_length = struct.unpack_from("<I", plaintext, position)[0]
        position += 4 + string_length
        position += 16  # file offset and size
        position += 16  # source MD5
        flags = struct.unpack_from("<I", plaintext, position)[0]
        position += 4
        if flags & 1:
            encrypted_count += 1
    return {
        "index_file_count": file_count,
        "index_encrypted_file_count": encrypted_count,
        "index_all_files_encrypted": encrypted_count == file_count,
    }


def inspect_index(
    apk: Path,
    expected_magic: bytes,
    key: bytes | None = None,
) -> dict[str, object]:
    with zipfile.ZipFile(apk, "r") as zf:
        sparse_name = next(
            (name for name in zf.namelist() if name.endswith("assets.sparsepck")),
            None,
        )
        if sparse_name is None:
            raise RuntimeError("APK has no assets.sparsepck entry")
        data = zf.read(sparse_name)
        if len(data) < 72:
            raise RuntimeError("assets.sparsepck is shorter than header")
        if data[:4] != expected_magic:
            raise RuntimeError(
                f"APK sparse magic mismatch: {data[:4]!r} != {expected_magic!r}"
            )

        flags = int.from_bytes(data[20:24], "little")
        salt = data[40:72]
        if not flags & 1:
            raise RuntimeError("PACK_DIR_ENCRYPTED flag is not set")
        if not flags & 4:
            raise RuntimeError("PACK_SPARSE_BUNDLE flag is not set")
        if salt == b"\x00" * 32:
            raise RuntimeError("encrypted directory salt is empty")

        leaked_asset_paths = [
            name
            for name in zf.namelist()
            if name.startswith("assets/")
            and (
                name.startswith("assets/scenes/")
                or name.startswith("assets/scripts/")
                or name.startswith("assets/assets/")
                or name.startswith("assets/.godot/")
            )
        ]
        if leaked_asset_paths:
            raise RuntimeError(
                "encrypted sparse bundle still exposes source paths: "
                + ", ".join(leaked_asset_paths[:5])
            )

        allowed_plaintext_entries = {
            sparse_name,
            "assets/_cl_",
        }
        hashed_asset_names = []
        unexpected_plaintext_entries = []
        for name in zf.namelist():
            if not name.startswith("assets/"):
                continue
            if name.startswith("assets/dexopt/") or name in allowed_plaintext_entries:
                continue
            leaf = Path(name).name
            if len(leaf) == 64 and all(c in "0123456789abcdef" for c in leaf.lower()):
                hashed_asset_names.append(name)
            else:
                unexpected_plaintext_entries.append(name)
        if unexpected_plaintext_entries:
            raise RuntimeError(
                "unexpected plaintext asset names: "
                + ", ".join(unexpected_plaintext_entries[:5])
            )
        if not hashed_asset_names:
            raise RuntimeError("no hashed asset entries were found")

        result = {
            "sparse_index": sparse_name,
            "magic": expected_magic.decode("ascii"),
            "pack_flags": flags,
            "directory_encrypted": True,
            "hashed_asset_count": len(hashed_asset_names),
            "salt_sha256_prefix": hashlib.sha256(salt).hexdigest()[:16],
        }
        if key is not None:
            index_info = decrypt_sparse_index(data, key)
            result.update(index_info)
            if not index_info["index_all_files_encrypted"]:
                raise RuntimeError("not every sparse-index file is encrypted")
        return result


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--apk", type=Path, required=True)
    parser.add_argument("--magic", required=True)
    parser.add_argument("--zipalign", type=Path, required=True)
    parser.add_argument("--apksigner", type=Path, required=True)
    parser.add_argument("--keystore", type=Path, required=True)
    parser.add_argument("--alias", required=True)
    parser.add_argument("--password-env", default="APK_KEYSTORE_PASSWORD")
    parser.add_argument("--key-file", type=Path)
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()

    magic = args.magic.encode("ascii")
    if len(magic) != 4:
        raise SystemExit("magic must be exactly 4 ASCII characters")
    apk = args.apk.resolve()
    if not apk.is_file():
        raise SystemExit(f"APK not found: {apk}")

    index_info: dict[str, object] = {}
    if not args.verify_only:
        patched = Path(
            tempfile.mktemp(prefix=f".{apk.stem}.patched.", suffix=".apk", dir=apk.parent)
        )
        try:
            patch_info = patch_sparse_index(apk, patched, magic)
            os.replace(patched, apk)
        finally:
            try:
                patched.unlink()
            except FileNotFoundError:
                pass

        sign_info = sign_and_verify(
            apk,
            zipalign=args.zipalign,
            apksigner=args.apksigner,
            keystore=args.keystore,
            alias=args.alias,
            password_env=args.password_env,
        )
        index_info.update(patch_info)
        index_info.update(
            {
                "zipalign_verified": True,
                "apksigner_verified": "Verifies" in sign_info["apksigner"],
            }
        )

    key = None
    if args.key_file is not None:
        key = bytes.fromhex(args.key_file.read_text(encoding="ascii").strip())
    final_info = inspect_index(apk, magic, key)
    print(final_info)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
