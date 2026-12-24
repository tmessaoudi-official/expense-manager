---
paths:
  - "packages/store/**"
  - "app/lib/start/**"
  - "app/lib/platform/**"
  - "app/android/**"
  - "app/ios/**"
---

# Expertise: encrypted storage, mobile security and privacy (expense-manager)

Scope: one encrypted SQLite file, one key, one network door. Written 2026-12-23 against commit 4a2af23.
## How an expert thinks here
- The ledger exists once, on one phone, with no server copy. Losing the key is losing the data.
- So "cannot read the key" and "there is no key" are never the same answer, and neither may erase anything.
- Encryption that is missing is silent: plain SQLite accepts an unknown pragma. Prove it on the bytes of the file.
- A write is safe only if a kill at any moment leaves the old state or the new one. Test with SIGKILL.
- The key and the file live in two stores with two write paths. Ask which one reaches the disk first.
- The network is an adversary and a clumsy friend: it answers late, half, huge, or with a sign-in page.
- The phone's clock is input, not truth. A stored time can lie in the future.
- Text leaves by side doors: exception text, system log, temporary files, system backup, the address of a request.

## Rules
1. Commit durability: WAL with synchronous=NORMAL "does lose durability" on a power cut; FULL keeps it. Check
   `PRAGMA synchronous` is 2 on the opened file. [Source: https://sqlite.org/pragma.html, opened 2026-12-23]
2. The `-wal` file is part of the database while it is there. Never copy, move or delete `ledger.db` alone.
   [Source: https://sqlite.org/wal.html, opened 2026-12-23]
3. Never unlink or rename the file under an open connection; close every connection before a swap.
   [Source: https://sqlite.org/howtocorrupt.html §2.5, opened 2026-12-23]
4. Sorts must not spill to a readable file: `temp_store` is 2. [Source: https://sqlite.org/pragma.html, opened
   2026-12-23]
5. Name the cipher in code; chacha20 seals each page with a tag. Pass a random key raw, never as a passphrase (proven
   here: `raw:` and `x'…'` open the same file). [Source:
   https://utelle.github.io/SQLite3MultipleCiphers/docs/ciphers/cipher_chacha20/, opened 2026-12-23]
6. The key: 32 bytes of the system's secure generator, kept under a Keystore key that cannot be exported.
   [Source: https://developer.android.com/privacy-and-security/keystore, opened 2026-12-23]
7. iPhone: "after first unlock, this device only" lets background work read the key, and it never moves to a new
   phone. [Source: https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlockthisdeviceonly,
   opened 2026-12-23]
8. Android 12+: `allowBackup="false"` does not stop phone-to-phone copy on every make. Both `cloud-backup` and
   `device-transfer` must exclude every domain, `device_*` and `external` included.
   [Source: https://developer.android.com/identity/data/autobackup, opened 2026-12-23]
9. iPhone: a file is left out of backups only by `isExcludedFromBackup`, and some operations reset it: set it at each
   opening. [Source: https://developer.apple.com/documentation/foundation/urlresourcevalues/isexcludedfrombackup,
   opened 2026-12-23]
10. MASVS-STORAGE-1: sensitive data is stored securely. MASVS-STORAGE-2: the app prevents its leakage.
    [Source: https://mas.owasp.org/MASVS/05-MASVS-STORAGE/, opened 2026-12-23]
11. A Dart timeout only stops waiting; the request goes on. Cut it with `AbortableRequest` and its `abortTrigger`.
    [Sources: https://api.dart.dev/dart-async/Future/timeout.html and
    https://pub.dev/documentation/http/1.7.0/http/Abortable-class.html, opened 2026-12-23]
12. The rate service gives no guarantee of staying up and asks to cache. A failure must cost nothing.
    [Source: https://frankfurter.dev/, opened 2026-12-23]
13. When `from` has no table, the service can answer with an older one: asked for 23 December, it gave the 21st. A row
    before `from` is normal, one after `to` is not. [Source: https://api.frankfurter.dev/v2/rates, opened 2026-12-23]
14. GDPR does not apply to a person's own household activity; it starts the day the maker receives data.
    [Source: https://gdpr-info.eu/art-2-gdpr/, opened 2026-12-23, a copy of the text and not the official journal]
15. Tunisia, organic law 2004-63, art. 3: outside the law when use is personal or family AND nothing is passed to
    third parties. "Nothing leaves the phone" is therefore what keeps the app outside it.
    [Source: https://www.ins.tn/sites/default/files/2020-04/Loi%2063-2004%20Fr.pdf, opened 2026-12-23]

## Classic failures
- A storage package that erases the key at the first Keystore error (`resetOnError`).
- A first run that overwrites the key of a ledger that is merely unreadable today.
- SQLite's own message in a log: it repeats the statement, its values, or the key pragma.
- A "last fetched" time written while the clock was ahead: nothing is fetched until that day comes.
- Data stored, follow-up step lost: the app is killed between two writes and nothing looks again.
- `break` inside a `switch` inside a loop: it leaves the switch, not the loop.
- A catch list that misses `HandshakeException`: it is neither a `SocketException` nor a `ClientException`.

## What counts as evidence
- Bytes of `ledger.db` and `ledger.db-wal`; pragmas read from the live connection; SIGKILL rounds on a real file.
- The real `IOClient` against a local hostile server, not a fake that throws what the author expected.
- The merged manifest and rules of the built package, not the source files. A real phone for Keystore and transfer.

## Review lens
- Which combination of key, file, marker and kill makes a new key, and could a ledger be lost by it?
- Can any error text that reaches a log or a screen hold a name, an amount or the key?
- What happens when the answer is late, endless, absurd, or refused by TLS? Who tries again, and when?
- What does each stored time mean if the clock was wrong when it was written? What finishes a half-done job?
