#!/usr/bin/env python3
"""Opens and writes a backup file without the app (docs/spec/06-architecture.md, section 9).

A second reading of the format, made from the spec and on another library: what the app
writes and only the app reads could be wrong on both sides. It needs libsodium.

  backup_file.py open FILE              the tables and how many rows each holds
  backup_file.py rewrite FILE OUT [N]   the same content, zipped and sealed again here, in blocks of N bytes

The passphrase is asked for, or read from BACKUP_PASSPHRASE.
"""
import base64
import ctypes
import ctypes.util
import getpass
import io
import json
import os
import struct
import sys
import zipfile

NONCE, SEAL, KEY = 24, 16, 32
ARGON2ID = 2


def sodium():
    name = ctypes.util.find_library("sodium")
    if name is None:
        sys.exit("libsodium is not installed")
    library = ctypes.CDLL(name)
    if library.sodium_init() < 0:
        sys.exit("libsodium does not start")
    return library


def key_of(library, passphrase, header):
    settings = header["key"]
    assert settings["function"] == "argon2id" and settings["passphrase"] == "utf-8-as-typed"
    salt = base64.b64decode(settings["salt"])
    # What libsodium fixes: other values need another library.
    assert settings["lanes"] == 1 and len(salt) == 16
    words = passphrase.encode("utf-8")
    key = ctypes.create_string_buffer(KEY)
    failed = library.crypto_pwhash(
        key, ctypes.c_ulonglong(KEY), words, ctypes.c_ulonglong(len(words)), salt,
        ctypes.c_ulonglong(settings["passes"]), ctypes.c_size_t(settings["memory_kib"] * 1024), ARGON2ID)
    if failed:
        sys.exit("no key: not enough memory, or settings that libsodium refuses")
    return key.raw


def bound(line, index, is_last):
    return line + struct.pack(">QB", index, 1 if is_last else 0)


def open_file(library, data, passphrase):
    end = data.index(b"\n") + 1
    line = data[:end]
    header = json.loads(line)
    assert header["format"] == "expense-manager-backup" and header["version"] == 1
    assert header["cipher"] == "xchacha20-poly1305"
    key = key_of(library, passphrase, header)
    content, start, index = b"", end, 0
    while start < len(data) or index == 0:
        stop = min(start + NONCE + header["block"] + SEAL, len(data))
        nonce, sealed = data[start:start + NONCE], data[start + NONCE:stop]
        extra = bound(line, index, stop == len(data))
        clear = ctypes.create_string_buffer(max(1, len(sealed) - SEAL))
        if len(sealed) < SEAL or library.crypto_aead_xchacha20poly1305_ietf_decrypt(
                clear, None, None, sealed, ctypes.c_ulonglong(len(sealed)),
                extra, ctypes.c_ulonglong(len(extra)), nonce, key):
            sys.exit(f"block {index} does not open")
        content += clear.raw[:len(sealed) - SEAL]
        start, index = stop, index + 1
    return header, content


def seal_file(library, content, passphrase, block):
    header = {
        "format": "expense-manager-backup", "version": 1,
        "key": {"function": "argon2id", "memory_kib": 19456, "passes": 2, "lanes": 1,
                "salt": base64.b64encode(os.urandom(16)).decode(), "passphrase": "utf-8-as-typed"},
        "cipher": "xchacha20-poly1305", "block": block, "photos": False,
    }
    line = json.dumps(header).encode() + b"\n"
    key = key_of(library, passphrase, header)
    count = max(1, -(-len(content) // block))
    out = line
    for index in range(count):
        clear = content[index * block:(index + 1) * block]
        nonce = os.urandom(NONCE)
        extra = bound(line, index, index == count - 1)
        sealed = ctypes.create_string_buffer(len(clear) + SEAL)
        library.crypto_aead_xchacha20poly1305_ietf_encrypt(
            sealed, None, clear, ctypes.c_ulonglong(len(clear)),
            extra, ctypes.c_ulonglong(len(extra)), None, nonce, key)
        out += nonce + sealed.raw
    return out


def main(arguments):
    if len(arguments) < 2 or arguments[0] not in ("open", "rewrite"):
        sys.exit(__doc__)
    passphrase = os.environ.get("BACKUP_PASSPHRASE") or getpass.getpass("Passphrase: ")
    library = sodium()
    with open(arguments[1], "rb") as file:
        header, content = open_file(library, file.read(), passphrase)
    with zipfile.ZipFile(io.BytesIO(content)) as inside:
        assert inside.testzip() is None
        parts = {name: inside.read(name) for name in inside.namelist()}
    if arguments[0] == "open":
        about = json.loads(parts.pop("ledger.json"))
        print("tables of version", about["schema"], "read on", about.get("made_at", "a day that it does not say"))
        for name, lines in sorted(parts.items()):
            rows = [json.loads(row) for row in lines.decode("utf-8").splitlines()]
            print(f"{len(rows):7} {name}")
        return
    again = io.BytesIO()
    with zipfile.ZipFile(again, "w", zipfile.ZIP_DEFLATED) as inside:
        for name, lines in parts.items():
            inside.writestr(name, lines)
    block = int(arguments[3]) if len(arguments) > 3 else header["block"]
    with open(arguments[2], "wb") as file:
        file.write(seal_file(library, again.getvalue(), passphrase, block))


if __name__ == "__main__":
    main(sys.argv[1:])
