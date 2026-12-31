#!/usr/bin/env python3
"""Patch a Godot 4 source tree with gdbe-style key sharding and custom magic."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path


MARKER = "GDBE_STYLE_KEY_SHARDS"


BUILDER_TEMPLATE = '''def encryption_key_builder(target, source, env):
    # GDBE_STYLE_KEY_SHARDS: reconstruct the compiled key through volatile XOR shards.
    import os

    src = source[0].read() or "0" * 64
    try:
        key = bytes.fromhex(src)
        if len(key) != 32:
            raise ValueError
    except ValueError:
        methods.print_error(
            f'Invalid AES256 encryption key, not 64 hexadecimal characters: "{src}".\\n'
            "Unset `SCRIPT_AES256_ENCRYPTION_KEY` in your environment "
            "or make sure that it contains exactly 64 hexadecimal characters."
        )
        raise

    shard_count = 6
    shards = [bytearray(os.urandom(32)) for _ in range(shard_count - 1)]
    final_shard = bytearray(key)
    for shard in shards:
        for i in range(32):
            final_shard[i] ^= shard[i]
    shards.append(final_shard)

    arrays = []
    for index, shard in enumerate(shards):
        arrays.append(
            f"alignas(64) static const uint8_t kScriptShard{index}[32] = {{\\n"
            f"{methods.format_buffer(bytes(shard), 1)}\\n"
            f"}};\\n"
            f"alignas(64) static const uint8_t kScriptPad{index}[32] = {{\\n"
            f"{methods.format_buffer(os.urandom(32), 1)}\\n"
            f"}};\\n"
        )

    has_key = "true" if any(key) else "false"
    lines = []
    for index in range(shard_count):
        if index == 0:
            lines.append("        volatile uint8_t value = kScriptShard0[i];")
        else:
            lines.append(
                f"        value = static_cast<uint8_t>(value ^ kScriptShard{index}[i]);"
            )
        lines.append(f"        (void)kScriptPad{index}[0];")

    with methods.generated_wrapper(str(target[0])) as file:
        file.write(
            f"""\\
#include <cstdint>

{"".join(arrays)}
bool has_script_encryption_key() {{
    return {has_key};
}}

void fill_script_encryption_key(uint8_t *p_out) {{
    for (int i = 0; i < 32; i++) {{
{chr(10).join(lines)}
        p_out[i] = value;
    }}
}}
"""
        )
'''


def replace_builder(text: str) -> tuple[str, bool]:
    if MARKER in text:
        return text, False
    pattern = re.compile(
        r"def encryption_key_builder\(target, source, env\):.*?(?=\ndef make_certs_header\()",
        re.DOTALL,
    )
    patched, count = pattern.subn(lambda _match: BUILDER_TEMPLATE + "\n", text, count=1)
    if count != 1:
        raise RuntimeError("could not locate encryption_key_builder in core_builders.py")
    return patched, True


def replace_header(text: str) -> tuple[str, bool]:
    original = "extern uint8_t script_encryption_key[32];"
    replacement = (
        "bool has_script_encryption_key();\n"
        "void fill_script_encryption_key(uint8_t *p_out);"
    )
    if replacement in text:
        return text, False
    if original not in text:
        raise RuntimeError("could not locate script_encryption_key declaration")
    return text.replace(original, replacement, 1), True


def replace_pack_reads(text: str) -> tuple[str, bool]:
    if "fill_script_encryption_key(key.ptrw());" in text:
        return text, False
    pattern = re.compile(
        r"(\t\tVector<uint8_t> key;\n"
        r"#ifdef TOOLS_ENABLED\n"
        r"\t\tif \(!p_decryption_key\.is_empty\(\)\) \{\n"
        r"\t\t\tERR_FAIL_COND(?:_V_MSG|_MSG)\([^\n]+\n"
        r"\t\t\tconstexpr uint8_t empty_key\[32\] = \{\};\n"
        r"\t\t\tif \(memcmp\(script_encryption_key, empty_key, sizeof\(empty_key\)\) == 0\) \{\n"
        r"\t\t\t\tkey = p_decryption_key;\n"
        r"\t\t\t\}\n"
        r"\t\t\} else\n"
        r"#endif\n"
        r"\t\t\{\n"
        r"\t\t\tkey\.resize\(32\);\n"
        r"\t\t\tmemcpy\(key\.ptrw\(\), script_encryption_key, 32\);\n"
        r"\t\t\})"
    )

    def replacement(match: re.Match[str]) -> str:
        error_line = next(
            line.strip()
            for line in match.group(1).splitlines()
            if "ERR_FAIL_COND" in line
        )
        return (
            "\t\tVector<uint8_t> key;\n"
            "#ifdef TOOLS_ENABLED\n"
            "\t\tif (!p_decryption_key.is_empty()) {\n"
            f"\t\t\t{error_line}\n"
            "\t\t\tif (!has_script_encryption_key()) {\n"
            "\t\t\t\tkey = p_decryption_key;\n"
            "\t\t\t}\n"
            "\t\t} else\n"
            "#endif\n"
            "\t\t{\n"
            "\t\t\tkey.resize(32);\n"
            "\t\t\tfill_script_encryption_key(key.ptrw());\n"
            "\t\t}"
        )

    patched, count = pattern.subn(replacement, text)
    if count != 2:
        raise RuntimeError(f"expected 2 encrypted pack read sites, patched {count}")
    return patched, True


def replace_magic(text: str, magic: str) -> tuple[str, bool]:
    value = int.from_bytes(magic.encode("ascii"), "little")
    pattern = re.compile(r"#define PACK_HEADER_MAGIC 0x[0-9A-Fa-f]{8}")
    replacement = f"#define PACK_HEADER_MAGIC 0x{value:08X}"
    patched, count = pattern.subn(replacement, text, count=1)
    if count != 1:
        raise RuntimeError("could not locate PACK_HEADER_MAGIC")
    return patched, patched != text


def write_if_changed(path: Path, updated: str, changed: bool) -> int:
    if changed:
        path.write_text(updated, encoding="utf-8", newline="\n")
    return int(changed)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source-root", type=Path, required=True)
    parser.add_argument("--key-file", type=Path, required=True)
    parser.add_argument("--magic", required=True, help="exactly 4 ASCII characters")
    args = parser.parse_args()

    key_text = args.key_file.read_text(encoding="ascii").strip()
    if len(key_text) != 64 or not re.fullmatch(r"[0-9a-fA-F]{64}", key_text):
        raise SystemExit("key file must contain exactly 64 hexadecimal characters")
    if len(args.magic) != 4 or not args.magic.isascii() or not args.magic.isalnum():
        raise SystemExit("magic must contain exactly 4 ASCII letters or digits")

    root = args.source_root.resolve()
    builder = root / "core" / "core_builders.py"
    header = root / "core" / "object" / "script_language.h"
    pack_cpp = root / "core" / "io" / "file_access_pack.cpp"
    pack_h = root / "core" / "io" / "file_access_pack.h"

    changes = {}
    for key, path, transform in (
        ("core_builders.py", builder, replace_builder),
        ("script_language.h", header, replace_header),
        ("file_access_pack.cpp", pack_cpp, replace_pack_reads),
    ):
        original = path.read_text(encoding="utf-8")
        updated, changed = transform(original)
        changes[key] = write_if_changed(path, updated, changed)

    original = pack_h.read_text(encoding="utf-8")
    updated, changed = replace_magic(original, args.magic)
    changes[pack_h.name] = write_if_changed(pack_h, updated, changed)

    print(
        json.dumps(
            {
                "marker": MARKER,
                "magic": args.magic,
                "magic_u32": f"0x{int.from_bytes(args.magic.encode('ascii'), 'little'):08X}",
                "changed_files": sum(changes.values()),
                "changes": changes,
            }
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
