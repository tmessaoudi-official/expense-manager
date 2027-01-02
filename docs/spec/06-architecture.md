# 06 — Architecture

How the app is put together: the pinned stack, the modules, encryption, background work, the one network door, and the
tests that hold every promise of the other chapters. Facts taken from outside carry a grade. "Read in its source"
means the published source of the exact version pinned below was opened on 2026-12-21.

## 1. Five choices everything else follows from

1. **One Flutter app for both phones.** The interface, the engines and the storage are shared. Native code is kept to
   what a phone only offers natively, and each piece sits behind an interface (§6).
2. **The engines are plain Dart.** They know nothing of the interface, the database or the clock. Time, rates and
   identifiers are handed to them, so a year of use can be replayed in seconds (§10.2).
3. **The phone is the only server.** The database is encrypted on the device. One module may open a network
   connection, to one host, for exchange rates.
4. **Words come from templates and figures from the fact registry** (`GRD-001`). There is no model and no text service
   (`DCN-021`, `DCN-024`).
5. **Every promise is a test that can fail.** Section 10.3 maps each guardrail to the test that holds it.

## 2. Pinned stack

Exact versions, with no caret and no range. All were read on the Dart package site and on Flutter's release list on
2026-12-21, and none is discontinued. The packages marked with a tick were resolved together under Flutter 3.50.3
[Verified: `flutter pub get`, 191 packages with their own dependencies]. That proves they can be installed together,
not that they work together on a phone: that is `VER-001`.

| Part | Package and version | Use | Resolved |
|---|---|---|---|
| Toolchain | Flutter 3.50.3, Dart 3.14.3 | | ✓ |
| Android build | Gradle 9.5.0, Android Gradle plugin 9.3.1, Kotlin 2.4.20. Built with Java 21, for Java 17 | The versions `flutter create` writes for this Flutter. The plugin's own checker stops on Java 17 [Verified: first release build, 2026-12-22] | - |
| Database | drift 2.36.0, drift_flutter 0.3.1, sqlite3 3.9.3 | Tables, queries, migrations, encryption (§5) | ✓ |
| State and navigation | flutter_riverpod 3.5.0, riverpod_annotation 4.0.8, go_router 18.2.1 | | ✓ |
| Interface | material_ui 1.14.0 | The Material widgets. Flutter 3.50.3 marks its built-in copy as deprecated and names this package instead [Verified: read in its source, 2026-12-22] | ✓ |
| Reminders | flutter_local_notifications 23.2.0, timezone 0.11.2 | `ENG-012` | ✓ |
| Background | workmanager 0.10.10 | One daily task, and one short job on demand (§8) | ✓ |
| Receipts | image_picker 1.2.4, image 4.13.1 | `CAP-007`; see §6.2 | ✓ |
| PDF receipts | pdfium_flutter 0.4.4, pdfium_dart 0.4.5, ffi 2.2.0 | The text and the picture of a PDF; see §6.2 | ✓ |
| Files | file_picker 13.6.3, android_file_picker 2.4.1, share_plus 13.3.1, path_provider 2.1.7 | Import, export, backup, giving a file to another app. The second is the part of the first on Android, named because only it forgets the last file that was picked | ✓ |
| Formats | csv 8.1.0, archive 4.7.1, xml 7.2.0 | CSV and Excel. The Excel packages were last published in 2024 and are not used: an Excel file is a zip of XML | ✓ |
| Security | flutter_secure_storage 11.2.0, local_auth 3.0.4, local_auth_android 2.4.0, local_auth_darwin 2.2.0, cryptography 2.9.0, crypto 3.0.8 | Key, lock, backup file, checksums. The two of the systems are named for their words, which the first gives in English only | ✓ |
| Values | decimal 3.2.7, intl 0.20.3, uuid 4.7.0, rrule 0.2.18 | Exact arithmetic, dates and words, identifiers, recurrence | ✓ |
| Charts | fl_chart 1.3.2 | The horizon | ✓ |
| Network | http 1.7.0 | Rates, and sealed backups to Google Drive (§7) | ✓ |
| Generated code | drift_dev 2.36.0, riverpod_generator 4.0.10, freezed 4.0.3, json_serializable 6.15.2, build_runner 2.17.2 | Build time only | ✓ |
| Used by generated code | freezed_annotation 3.1.0, json_annotation 4.12.0 | | ✓ |
| Tests and lint | test 1.32.0, mocktail 1.0.5, very_good_analysis 11.1.0, analyzer 14.8.0 | Build time only. `test` is an older version on purpose: the newest one does not install beside this Flutter's own test package | ✓ |

Not installed yet: home_widget 0.11.0 for v1; powersync 2.6.5 and drift_sqlite_async 0.3.1 for v2.

**Native libraries named by the app itself:** `com.android.tools:desugar_jdk_libs:2.1.5` (§3), `androidx.work:work-runtime:2.11.2` (the version
of workmanager, for the job of §6.5), `cz.adaptech.tesseract4android:tesseract4android:4.9.0` (the reader of receipts, §6.2), and
`com.google.android.gms:play-services-auth:22.0.0`, which `packages/drive_access` asks for a token of Google Drive
(§7). The others come with the packages above. `tool/check_platforms.dart` fails on one that is not written here, and on any other way of naming
one in a Gradle file.

**Not used, and why**

| Package | Reason |
|---|---|
| sqlcipher_flutter_libs, sqlite3_flutter_libs | End of life. drift_flutter still pulls in their empty last versions, so the ban below looks at direct dependencies only |
| notification_listener_service | It reads the notifications of every app, keeps nothing while the app is closed, and cannot filter before the text reaches Dart [Verified: read in its source]. That breaks acceptance 2 of `CAP-004`. A small service of our own replaces it (§6.1) |
| Google ML Kit text recognition | Sends usage data to Google and reads no Arabic script (`DCN-024`) |
| Any analytics, crash upload, advertising, hosted model or hosted recognition client | `GRD-015` |

**How the pins are enforced** (`FND-001`)

1. `pubspec.yaml` names Flutter and Dart exactly. Another version stops at the first command with "requires Flutter
   SDK version 3.50.3, version solving failed" [Verified: tried with one different Flutter and one different Dart
   version; both refused].
2. `pubspec.lock` is committed, and the build server installs with the option that refuses a changed lock file.
3. The Gradle wrapper carries the checksum of the Gradle it downloads, and `tool/check_platforms.dart` compares the
   wrapper itself with the checksum Gradle publishes. It also holds the list of the files and settings Gradle reads, and
   refuses one more. The Android libraries that come with the packages have no checksum yet.
   The iPhone build records the Xcode version it ran with.
4. `tool/check_deps.dart` reads the direct dependencies of every member of the workspace and fails on a package
   outside the table above; the packages that come with the Flutter SDK are let through. Adding a package means adding a row here, with its use, in the same
   change.
5. The pins are re-read once at the start of Foundations, then moved only on purpose, one group at a time, with the
   whole test suite.

## 3. Supported systems

| | Minimum | What sets it |
|---|---|---|
| Android | 7.0 (API level 24) | Flutter 3.50.3 and five of the pinned plugins |
| iPhone | iOS 15.0 | Flutter's own project template and image_picker |

[Verified: read in the build files of the pinned packages and of a generated project.] Both are to be confirmed by a
real build [VERIFY: VER-007].

1. The app compiles against Android API level **37**, because flutter_local_notifications 23.2.0 needs it. That is
   above Flutter's default of 36 and must be set by hand, with core library desugaring switched on. It was made for
   Android 17, and targets API level **37** (user ruling 2026-12-23).
2. The two minimums are written as numbers in the Gradle file and in the Xcode project. A test compares them with the
   table above, so `NFR-005` cannot drift.
3. Notification capture does not work on Android phones the system marks as low on memory, up to Android 10, nor in a
   work profile [Verified: Android reference]. The capture settings say so instead of failing quietly.

## 4. Modules

Four packages in one repository. The boundary between them is their list of dependencies, so breaking a rule is a
build error, not a review comment.

```text
packages/engines   plain Dart: money, currencies, parsing, every ENG item, the fact registry, templates
packages/store     drift tables, migrations, encryption, repositories; depends on engines
packages/drive_access   the way to a token of Google Drive on Android (§7); depends on Flutter only
app                Flutter: screens, state, platform channels, network; depends on all three
```

| Rule | Held by |
|---|---|
| `engines` depends on neither Flutter, drift nor http (`NFR-003`) | Its `pubspec.yaml`, checked by `tool/check_deps.dart` |
| Engines take `today`, "now", the time zone and new identifiers as inputs. They never read the clock | A lint that bans `DateTime.now` outside `app` |
| Money is a value type: minor units and a currency. It has no conversion to `double` | The type has no such member. `tool/check_engine_code.dart` bans floating point in `engines` and `store`, queries included |
| Two currencies are never added outside the conversion engine (`CUR-001` acceptance 3) | `Money` refuses it when the code runs. `tool/check_one_currency.dart` refuses code, in Dart or in a query, that adds the bare minor units |
| Only `store` writes to the database. A change that touches several rows is one transaction (`NFR-004`) | Repositories are the only public surface of `store` |
| Only one file in `app` creates a network client | §7 |
| A screen shows engine results and holds no calculation of its own | Review, and golden tests that feed fixed results. `tool/check_engine_code.dart` refuses to multiply, divide or turn into a `double` an amount in `app` |

**Inside `app`.** `platform/` holds what talks to the phone, `start/` the opening of the ledger and the language,
`ui/` the screens, `l10n/` the texts. A provider opens the ledger once; the screens see one of the states of §5.2 and
never the reason in code. The language is a `Setting` of this phone, `system`, `french` or `english`:
no `Member` exists before the first run. A phone set to Arabic gets French until Arabic is there.

**Texts.** `app/lib/l10n/app_fr.arb` is the source and `app_en.arb` its translation. Each text says where it is used.
`tool/check_texts.dart` fails on a text written in a file that builds widgets, and on generated code older than the
translations. Tests hold both languages to the same keys, the calm wording of [05-ux.md](05-ux.md) §1, and French
spaces.

**One write path.** Quick add, file import, migration, receipts and captured notifications all produce the same draft
and pass through the duplicate guard (`ENG-006`) into one `saveTransactions` operation. A new way in is an adapter,
never a second way to write.

An entry that breaks an invariant is refused with everything that came with it. The database never sees the clock or
makes an identifier: each write is given a `Change`, the instant, the user's day and a source of UUIDv7.

**What the screens watch.** A screen listens to queries, and a saved change refreshes what depends on it.
Safe-to-spend and the horizon are recomputed from the ledger at each reading, and kept nowhere: with 50 000 entries that
takes a fraction of a second (`NFR-001`), and no figure can be older than the ledger.

## 5. The database and its key

### 5.1 Encryption

The database is SQLite built with SQLite3 Multiple Ciphers, chosen in `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

At every opening, in this order: a check that a cipher is available, a busy timeout, the cipher by name, the raw 256-bit
key, a first read that tells a wrong key at once, the version, and only then what writes: write-ahead logging, temporary
data in memory only, and foreign keys. The app and its background task use the same function. The check is a real error
in release builds, not an assertion, because an SQLite without encryption would open silently. An error that leaves the
database carries SQLite's code and nothing else: its own text repeats the statement and its values, which are the user's
data or the key. The same opening adds the function `category_words` (`ENG-026` rule 1), so that the words of thousands of
labels are cut and counted beside the database and not on the screen's thread.

[Verified on Linux, 2026-12-21, with the pinned versions: the file does not start with SQLite's own header, a known
payee name is absent from its bytes, it reopens with its key after a schema change, and it is refused with a wrong key
or with none.] The same proof on an Android phone is [VERIFY: VER-001], on an iPhone [VERIFY: VER-014].

### 5.2 The key

| Question | Rule |
|---|---|
| Where does it come from? | 32 random bytes from the system's secure generator, made once, on first start |
| Where is it kept? | Android: encrypted under a key held by the Android Keystore. iPhone: in the Keychain, as "after first unlock, this device only", so the daily refresh can open the database and no backup carries the key |
| Is it tied to the fingerprint? | No. The app lock is a screen gate: the unlock call answers yes or no and gives no key. Settings describe it that way and never as encryption |
| What if the storage package cannot read it? | Its default is to **erase** the key and answer with the sentence "Data has been reset" in the key's place [Verified: read in its source]. The app sets `resetOnError: false` at every use, in background code too. A test fails if the option is missing |

**Start-up states.** The two halves, key and file, can go out of step, and only one combination is a first run:

| Key | Database file | The app does |
|---|---|---|
| absent | absent | First run: make a key, create the database |
| present | present | Open it |
| present | absent, and no other file of a ledger beside it | First run with a new key. Seen after a reinstall on iPhone, where the Keychain may outlive the app [Unverified: not tested] |
| absent or unreadable, or the file does not open with it | present | **Never** makes a new key. A recovery screen offers: try again, restore a backup, or start over after a typed confirmation. The file is kept until then |
| present, phone not yet unlocked since restart | present | Background work stops quietly. Nothing is shown and nothing is reset |
| unreadable | absent | First run: there is nothing to lose. The new key replaces the unreadable one |
| any | written by a newer version of the app | "Update the app". Starting over is not offered |

The new key is written, read back, and only then is the file created. Killed in between, the next start finds a key
without a file: a first run again. The files are `ledger.db` with the log of SQLite, and `ledger.replaced.<n>.db` for each
ledger that a restore replaced (§9). While any file named `ledger.…` is there without the database, no new
key is made. Another file, `first_run`, stands beside the database until its empty tables are saved. A database without
tables is a first run to finish when that file is there, and lost content, so the recovery screen, when it is not.
Openings wait for each other, so that a double tap never makes two keys.

**Erasing everything** (`TRU-006`). A file, `erasing`, is written first, and the ledger never opens again while it is there: an
app that is closed in the middle goes on at the next start. In this order go the secrets, the name of the last file that was
picked and the temporary files of the app, the database, what is not of the ledger in its folder, the other files of the
ledger; `erasing` then becomes `erased`. Starting over on the recovery page takes the folder in the same order: a database without its
log would open as it once was, and one that is gone before the rest makes the next start ask again. `erased` is written as soon
as a ledger was deleted, and goes when a new one opens: as long as none does, at the next starts too, the page says that the
old one was erased, or that a part of it is left. Nothing is ever deleted because of that file. A backup that is on its way to Google Drive at that moment may still arrive there: it is sealed, as the others.
`test/erased_places_test.dart` fails when the app keeps something in a place that is not one of these, and when it uses a package that is not in its list.

**The app's own PIN.** `TRU-001` counts wrong PINs, so the PIN belongs to the app and not to the phone. Only a salted
Argon2id hash of it is kept, in the ledger itself, beside the number of failures: the ledger is sealed already, a write
that returned is on the disk, and nothing is left behind when it is erased. A failure is written before the PIN is compared, so
closing the app takes none back. A wait is measured by the time since the phone started, sleep included, which no
setting moves; after a restart the whole wait begins again. The fingerprint or face check uses the system's prompt
without its own code fallback, opens during a wait too, and clears the failures.

A forgotten PIN is replaced after the finger, or the passphrase of the last backup, saved, sent or restored: a mark of
its key is kept with that backup's date, and opens no backup. The passphrase shares the count and the waits of the
PIN. With neither, all that is left is to erase the app: a file
says so first, and the app deletes the ledger, its copies and what it keeps for Google Drive before it opens anything, at the
next start too when it was cut short.

So whoever holds the open phone and does not know the PIN is asked for it, or for the finger, before a new passphrase, a
restore, a longer delay, another PIN, the finger, or no lock at all: at the moment it is about to be done, not when its page opens.
Whoever comes back to the app may be someone else, long before it locks: leaving it closes such a question and the page for
another PIN, and covers a passphrase that was being typed, which is shown again only to one who is recognised. The lock
itself begins anew, with nothing of what was half done.

The lock stands above every page, with its own messages and no page of its own to close: what is below stays as it
was, half typed entries included, unseen, unheard and out of reach. It comes at each start, and when the app was out of
sight for the delay. If it cannot be read whether there is a lock, the ledger is not shown.

**Receipt photos.** Each is a separate file sealed with XChaCha20-Poly1305 under a key derived from the database key
(HKDF-SHA256, with its own label), with a fresh random nonce stored in front. There is no second key to lose. The
picker's temporary copy is deleted once it is read into memory. A test reads the stored file and fails when it
finds an image header. A photo that was taken while the phone had closed the app is asked for at the next start, before the
temporary files go; an empty file that stands there while the user is at the camera, one for each time, says that one may still come. It is asked for again for a
few seconds, and when it does not come the folder waits for the start after. The user is told, in words that are true too when they had left the camera without a photo. Until a page reads it, it is in memory alone, and so is what is to be told: both
are gone when the phone closes the app again before that, and when all is erased. The folder is not emptied while a camera is open. A copy of a picture that broke off is
deleted at once. A picture of more than 40 million points is refused with a sentence, from what its head says before anything opens it: the phone would open it whole, and close the app. A JPEG of a single pass, as a camera makes it, is not: it is opened small at once. A damaged HEIC can still close the app on Android 16, inside Flutter: its copy is deleted by then, and nothing is lost. On an iPhone the picker writes in a folder that iOS empties itself; what the app reads there is deleted at once.

System backups are switched off for the app's data on Android, for cloud backup and for phone-to-phone transfer. The
second needs a rules file of its own: on some makes `allowBackup="false"` does not stop it. On
iPhone the database sits in the application support folder and is excluded from backup. At an uninstall, Android 10 and later
ask whether to keep the data (`hasFragileUserData`): kept, the next install opens it, for the key stays too [Verified: on an
emulator of Android 17, 2026-12-29]; otherwise everything is erased. An iPhone always erases it. Moving to a new phone
therefore goes through the encrypted backup file (`TRU-002`), and first run says so.

### 5.3 Migrations

Each step, the check of every link and the version number are saved in one transaction, so an app killed in the middle
starts again from a whole database, a step that breaks a link is not saved, and two openers never run a step twice. Each
schema version is exported to a file that is committed. A test builds every earlier version, fills it, migrates it and
compares both the shape and the rows. A build whose tables changed without a new version number fails. One more test
alters a column in a copy and requires the migration tests to notice (`FND-003`). Version 1 is the one of the trial of
2026-12-23 and never changes again. Neither does version 5: it is the first that a backup file can hold, and a sample
of one is committed (`app/test/backup/`). Another version that was given to nobody yet may still be changed in place. The statements
of a step are written out, so that it goes on making what its version had. `tool/check_store.dart` holds the export, `tool/check_tables.dart` compares it
with [02-data-model.md](02-data-model.md), and the migration tests read the sample rows of each version.

### 5.4 More than one opener

The daily task and the short job of §6.1 run in a Flutter engine of their own, so each opens a second connection.
Write-ahead logging and the busy timeout make that safe. Background writes are short, and every engine result can be
recomputed, so a killed task loses nothing. The background task never creates, migrates or repairs a database. After an
update of the app it waits until the app was opened once; reminders already handed to the system keep firing meanwhile.

A database engine tells only its own opener of a change. So the app reads its open lists again when it comes back to the
front. A long import keeps the others waiting longer than the busy timeout: an open list keeps what it shows and tries
again, and a background task leaves its work for its next run.

## 6. Native pieces

Each sits behind a Dart interface with a fake for tests. None of them may open a network connection, and none may keep
readable text on disk.

### 6.1 Notification capture (Android)

A Kotlin `NotificationListenerService` of about 200 lines, off until the user turns capture on.

1. **First statement: is this app ticked?** If not, return. Nothing is read, copied or logged for any other app.
2. For a ticked app it reads the title, the text and the long text, and adds one record to a queue: application, time
   posted, notification key, text.
3. The queue is needed because the service runs when no Dart code does. Each record is encrypted with a key of its own
   that is made in the Android Keystore and never leaves it. The database key is not used here: native code never
   needs it.
4. The list of ticked apps is a small private file written by the settings screen and read by the service. It holds
   application names, and the time capture was switched on.
5. After queuing, the service asks the system for one short background job, unless one is already waiting. The job
   empties the queue: it parses each record with the templates, writes `PendingCapture`, deletes the record and posts
   `NTF-006`. The queue is also emptied on start, on return to the front and in the daily task.
   `PendingCapture.source_key` is unique, so a notification read twice is ignored, also after it was confirmed or
   dismissed.
6. When the system connects the service, it also reads the notifications still in the tray, to catch what arrived in
   between, but none posted before capture was switched on.
7. The queue holds at most 200 records and drops the oldest. Dropping is counted and shown in the capture settings, so
   a gap is never silent.
8. Switching capture off disables the service, deletes the queue and its key, and deletes pending captures (`CAP-004`
   acceptance 5). "Delete everything" does the same.

From Android 15 on, the system hides the text of a notification in which it detects a one-time code [Verified: Android
documentation]. Such a payment arrives without its amount and is offered as "unparsed". What a real phone delivers is
[VERIFY: VER-002], and whether it survives closing the app and a restart is [VERIFY: VER-003].

### 6.2 The receipt reader

`ReceiptReader` takes a prepared photo and returns lines of text from top to bottom, or "not readable". `ENG-025` sees
only those lines, so the reader can change without touching a rule.

| | Candidate | What is known |
|---|---|---|
| Android | Tesseract through Tesseract4Android 4.9.0 and a small channel of our own, with the French language file shipped in the app | It takes the photo in memory and the page option it needs, and returns text. It asks for no permission, so it cannot use the network [Verified: its manifest] |
| iPhone | Apple's own text reader, through a small Swift channel | The package above cannot be built for iPhone without files placed by hand [Verified: iPhone build of 2026-12-22]. Whether Apple's reader handles Arabic is unknown |

On Android it is built before the 20-receipt test is complete, because the user asked for receipts first: the six receipts of
31 December 2026 gave their six totals [Verified: read with the same program and the same language file on a computer]. The
test goes on with the receipts to come, those of Tunisia first [VERIFY: VER-010], and says whether the Arabic file is added
too. On iPhone it is settled after step 1 [VERIFY: VER-014]; until then the iPhone build has no reader.

A Flutter package cannot be listed for one platform only: with tesseract_ocr 0.6.0 in the list, which uses the same library, the
iPhone build stops, because it asks for two components that its author never published [Verified: iPhone build of 2026-12-22].
It also ignores the page options on Android. So the app has a channel of its own.

**Where the library comes from.** It is published on JitPack only, which builds what it is asked for and can build it again. The app
takes that one group from there, and `app/android/gradle/verification-metadata.xml` holds the checksum of each of its files: a
build with another file stops. `tool/check_platforms.dart` fails when either changes.

The language file is copied to the code cache of the app, which the phone empties at each update, because the library
opens it by its name. It holds nothing of the user.

**A PDF** (`CAP-007` acceptance 12) is opened by PDFium, the PDF code of Chrome, on both systems. Each character comes
with its place on the page, and the lines are put together from those places, so the columns of a receipt stay columns;
`ENG-025` sees them as it sees a photo. A page without text is drawn, 1400 points wide and 12 800 long at most, and goes
through the reader above; the first three pages are read so, and ten are shown. A page that would be under 100 points
wide at that length is left out, and so is one that is missing. All of it runs away from the screen, one PDF at a time.
One that takes more than a minute is given up, and no other is opened until it ends: nothing can stop the library. A PDF
made to fill the memory can still close the app; it is kept only once it was opened and drawn, so it does so once. A
script in a PDF never runs: the build used holds no engine for one. The first build of each version downloads PDFium
from its publisher and compares it with a checksum that is written in the package; it adds about 3.4 MB to the app. The
licences of the native libraries are in `app/licences/native_libraries.txt`, which the build puts beside those of the
packages.

If no reader is good enough on a platform, `CAP-007` acceptance 7 already describes
the result: quick add opens with the photo attached.

### 6.3 Sharing a file or an image to the app

Any app of the phone can send anything to this one, so little is taken, and by one door: `SharedFile.kt`, a small
channel of the app. It takes one picture or one PDF at a time, by the content address that Android gives with the right
to read it. A path, and an address of the app's own files, are refused, and the user is told: they would be read with
the rights of this app. The file is read in memory, away from the screen, up to 40 MB counted as they come, and is given
up after a minute. Up to five wait, each opened in its turn. Nothing of it is written down before it is sealed, and the
name that the other app gives it is not used. The app has one screen only (`singleTask`), so a shared file never opens a
second one on the same ledger; the cost is that a camera left open closes when the app is opened again by its icon. What
is shared waits for the lock (`TRU-001`), and goes with the rest when all is erased.

The package receive_sharing_intent 1.9.0 was planned for it and is not used: it copies the file under the name that the other app
gives, unchecked, which can overwrite the files of this one [Verified: read in its source, 2026-12-31].

On iPhone it needs a second program in the bundle, a share extension, and a shared storage group. That is a native iPhone piece, which this
spec places in v1 (`CAP-014`). In step 1 an iPhone user picks the photo or the file from inside the app.

### 6.4 Screen privacy

One Android switch, the secure-window flag, blocks screenshots and hides the task-switcher picture together. From
Android 13 on, a second one, `setRecentsScreenshotEnabled`, hides only the task-switcher picture [Verified: Android
reference, added in API level 33, opened 2026-12-21].

| System | Task switcher (`TRU-001`) | Screenshots (`TRU-004`) |
|---|---|---|
| Android 13 and later | Always hidden, by the second switch | Blocked only while "hide amounts" is on, by the flag |
| Android 7 to 12 | Always hidden, by the flag | Always blocked, because the flag does both |
| iPhone | A cover view is placed when the app leaves the front | Cannot be blocked |

### 6.5 Time zone

Reminders are set for a local hour, so the app must learn when the zone changes. It turns that hour into an instant with
the clock of the phone, which knows the zone and its summer time, and gives the notification package that instant: the
name of the zone is not needed. On Android a small receiver hears the change and asks for the same short background
job as §6.1, which recomputes the reminders; the notification package itself reacts to a restart only [Verified: read
in its documentation]. On iPhone a closed app is assumed not to be told [Unverified: not looked up or tested;
`VER-014` observes it], so the correction comes at the next opening or refresh.

## 7. The one network door

One file, `app/lib/platform/network.dart`, creates the only network client, behind a door that knows the hosts of one
list. `RateClient` and `DriveClient` ask through it and make none.

| Host | What for | When |
|---|---|---|
| `api.frankfurter.dev` | Reference rates of the Tunisian central bank, of the European Central Bank, and the blended rate, all in one format | Once a day per provider, and once per range when an import needs older dates |
| `www.googleapis.com` | The Google Drive of the user (`TRU-008`) | Never before the user has connected it. Then as often as they chose, and at each action they ask for: connect, send now, the list, put back, delete |

1. A request for rates holds a currency pair, a provider and dates. It holds no amount, no identifier and no text from the user.
   It can still tell the service that this address is interested in, say, the dinar. The settings page says that in
   one sentence.
2. Any other host is refused before a connection is made, a redirect to another host included.
3. The page "what this app can contact" is drawn from the same constant. It cannot be out of date.
4. `guard_no_paid_service` fails when the list, or a file that asks through the door, names another host. `guard_no_network` runs
   the whole app against a recording client and fails on any other request.
5. Those two tests watch Dart code. Native code could bypass them, which is why §6 forbids it a connection and
   `tool/check_network.dart` looks for one in it, why every
   native dependency is listed in §2, and why the release test of `WPK-040` also records the phone's real traffic for
   one session.
6. The Android release build asks for the internet permission, because rates need it. A test compares the permissions
   of the built package with a committed list and fails on any other. It grows as features arrive. When they are all
   there, the list holds: internet, network state, notifications, exact alarms, start after restart, vibration,
   fingerprint or face, the wake lock and foreground service of the background package, and the private permission
   Android's own library declares for the app itself. The exact names are in `tool/android_permissions.txt`. The
   camera and gallery are reached through the system's own screens.

**Google Drive.** The user picks an account on a page of Google, at each connection anew, which gives the app a token
that opens the files the app itself made and no other (`drive.file`). The token comes from Google's services on the
phone, through `packages/drive_access`: a plugin, because the daily task runs in an engine that knows only plugins. The
token is kept nowhere; one that is refused is forgotten and asked for once more, and only a tap of the user shows
Google's page. A request holds the name of a file, which is its date, the instant and the phone it was made on, a number
drawn at random for this install, and sealed bytes. The files lie in a folder the user can see, named after the app. A
file is sent in one piece to an address Drive gives first, on the same host or not at all, so that a transfer that is
cut leaves nothing. Drive then says its size and its SHA-256: another one is put in the trash, and the backup was not
sent. A download stops at 256 MiB, or at the first byte when it is not ours. That a token is given with the app closed,
that a new install sees the files of the former one, and what the page of Google shows are to be seen on a real phone
[VERIFY: VER-015].

**What was checked.** On 2026-12-21 the service gave the central bank's rate of 18 December as 3.3353 dinars for one
euro and 0.0190967 for one yen. The bank's own page printed 3,3353 for 1 euro and 19,0967 for 1000 yen: the same
figures once divided by the unit [Verified: both opened]. It returned no row for 17 December, and why is not known.
Several days compared from a real phone is [VERIFY: VER-005].

**If the service disappears.** It gives no guarantee of staying up. Rates already stored keep working, the user can
type one (`CUR-002`), and two adapters can replace it behind the same interface: the bank's page (`www.bct.gov.tn`, a
web page in an old encoding, dinar rates only) and the European Central Bank's file (`www.ecb.europa.eu`, no dinar).
Neither is built in step 1 nor on the list of allowed hosts. The bank's terms allow personal use only [Verified: its
terms page], so rates are fetched by each phone and never shipped with the app or passed on.

## 8. Background work and reminders

1. **Everything is right when the app opens.** Background work only makes it right sooner. `NFR-006` acceptance 2
   tests the app with background work switched off.
2. One daily task: fetch rates, send a backup to Google Drive when it is time (§9), move occurrences forward, recompute the horizon, check the ledger (`ENG-014`), top up
   reminders, empty the capture queue. Each step stands alone and may be cut short. On Android there is also one short
   job on demand, started by a captured message (§6.1) or a time-zone change (§6.5). It empties the capture queue and
   recomputes the reminders, nothing else. When it is late, the payment waits: nothing is lost and nothing is claimed.
3. Android runs it once a day at a time it picks. On iPhone the system decides whether and when, for at most 30
   seconds, and the requested interval is ignored [Verified: read in the package's source, and Apple's documentation]
   [VERIFY: VER-008]. The app asks for it at each start. Android leaves one that waits as it is; an
   iPhone counts the day again from that start, which has just done the same work. The task waits twenty
   seconds for the rates, all questions together, then stops by itself. A run that fails is not
   repeated: the next start of the app, or the next day, does the work. The system's log gets no word of the ledger.
4. Reminders are handed to the system in advance, so they fire with the app closed. iPhone keeps only 64 waiting
   notifications per app. The app hands over 48 (`ENG-012` rule 6) [VERIFY: VER-006] [VERIFY: VER-014].
5. On Android the app asks for `SCHEDULE_EXACT_ALARM`, which the user grants, and not for `USE_EXACT_ALARM`, which
   store review restricts. Without the grant, reminders are still scheduled, but the system may delay them, and the
   app says so.
6. If that grant is withdrawn, the notification package drops its waiting reminders without a word [Verified: read in
   its source]. The database is therefore the only truth: each opening compares what is wanted with what the system
   holds.
7. A reminder still in the tray, or opened, was shown. Without one of these two, nothing
   proves that it was shown or that it was not, and the app never claims to know (`OBL-003`).

## 9. The backup file

One file the user keeps wherever they like, readable on both platforms (`TRU-002`).

| Part | Content |
|---|---|
| Header, readable | A format name, the format version, the settings of the key function, a fresh random salt, the block size, whether photos are inside |
| Blocks, each sealed separately: 24-byte nonce, sealed bytes, 16-byte seal | 1 MiB each of a zip that holds the schema version, the rows as JSON lines per table, and the photos when the user includes them |

The header is one line of JSON that ends with a line feed:

```json
{"format":"expense-manager-backup","version":1,"key":{"function":"argon2id","memory_kib":19456,"passes":2,"lanes":1,
"salt":"<16 bytes, base64>","passphrase":"utf-8-as-typed"},"cipher":"xchacha20-poly1305","block":1048576,"photos":false}
```

Each block is sealed together with that line as it stands in the file, its own number (8 bytes, big-endian, from 0)
and one byte, 1 for the last block and 0 for the others. The zip holds `ledger.json`
(`{"schema":7,"made_at":"2026-12-29T05:12:00.000Z"}`: the version of the tables, and the instant the rows were read, which
a file of before version 7 may lack) and one `rows/<table>.jsonl` for each table: a row on each line, its columns by name, whole numbers, texts and nulls only.
A backup that goes to Google Drive has one more field in that line, `"file"`: 16 random bytes, new for each file.
`tools/backup_file.py` opens and writes such a file without the app, on another library.

1. The key comes from the passphrase through Argon2id (19 MiB of memory, 2 passes, 1 lane, the minimum OWASP names).
   The settings are in the header, so they can be raised later without breaking old files. A header that asks for more
   than 256 MiB, 16 passes or 8 lanes is refused before any work. It runs off the main thread, with progress. The
   passphrase becomes bytes as it was typed; the header names that rule, so that it can change.
2. Each block is sealed with XChaCha20-Poly1305 and a fresh random nonce. A test reads a file and fails when two
   blocks share a nonce. Its number, a "last block" mark and the header are part of what is authenticated, so a block
   cannot be moved, repeated or cut off unnoticed. The package's own streaming mode is not used: it hands out data
   before the seal has been checked [Verified: read in its source].
3. Restoring reads and checks **every** block first. A wrong passphrase stops at the first one, and nothing has changed.
   The rest is one transaction of the ledger that is open, which SQLite makes whole or not at all: the pending writes are
   folded into the file; the file, sealed as it is, is copied aside; every row goes except the shipped ones; the rows of
   the backup come in, brought up to this version; links and invariants are looked at; the copy gets its name; and all of
   it holds at once. The key stays. A second connection, such as the daily task, waits meanwhile. Rates that were asked for
   the former ledger are not kept in the new one. A test stops before each statement, another kills the process, and both
   find one complete ledger every time. The copy is kept until the next start of the app, then deleted once the ledger has
   opened. No room for it, or a ledger that stays busy: a refusal in words, and nothing has changed.
4. Rows, not the database file, go into the backup: that is what lets a backup from Android open on iPhone and in a
   later version.
5. **Tables inside:** every synced table; plus `Setting`, `CaptureTemplate` rows made by the user, and `FxRate`,
   because transactions point to its rows. Each key of `Setting` says whether it travels: an entry half typed and the
   result of the last look at the ledger stay. **Left out:** `ScheduledNotification`, `PendingCapture`, `AskHistory`
   and the shipped reference tables, which are rebuilt or belong to one phone. The
   lock is never in it: it belongs to the phone. After a restore on another phone it is off, and the app offers to set
   one; a phone that has one keeps it. A test lists the tables of the schema and fails when one is named in neither list.
6. The photos are opened on export and sealed again under the new phone's key on restore. Restored without photos, a
   receipt keeps what was read and shows "photo not in this backup".
7. The passphrase is never stored and cannot be recovered. The backup screen says so before the first backup and asks
   for it twice. It has at least 12 characters; a space at its end is pointed out, and kept or taken off as the user says.
   Its strength is shown in words, as advice: weak when it has fewer than 6 different characters, no letter (a date, a
   phone number), one part again and again, or characters in their order; strong from 20 characters on; good otherwise.
8. **Backups that go by themselves** (`TRU-008`). They are the same file, and open with the passphrase alone. The phone
   keeps the key made from the passphrase, with its salt and its cost, as one entry of secure storage, read back after it
   was written and tried against the passphrase. Files of one key share their salt; `"file"` makes the line of each its
   own, so that a block of one cannot stand in another. The account and the identifier of the install are kept there too
   and outlive a restore. How often, when the last one went and what is wrong belong to the ledger and do not travel, so a
   ledger that was put back sends nothing until the user says so. One run at a time takes its turn in the ledger, for ten
   minutes at most. It looks again before Drive hears of it, and just before the bytes go. What it did is written in one
   go, and only when the ledger, the account and the key are still the ones it began with.

## 10. Security and tests

### 10.1 What is defended

| Threat | Defence | Held by |
|---|---|---|
| Lost or stolen phone, locked | Encrypted database, key in the system's keystore | Test of §5.1 |
| Someone picks up the unlocked phone | App lock, hidden amounts, covered task switcher | `TRU-001`, `TRU-004` tests |
| A copy of the app's files, or a cloud backup of the phone | Database and photos are useless without the key; system backup is off | Tests of §5.1 and §5.2; a check of the built manifest |
| The backup file falls into other hands | Argon2id and sealed blocks. A weak passphrase stays weak: the screen shows its strength and refuses fewer than 12 characters | Known-answer tests |
| A hostile import file | Size and row limits, a zip that expands more than 100 times is refused, no external XML entities, no formula ever run | Fuzz tests on CSV, zip and XML |
| A forged payment message | A capture is a proposal and never a transaction (`CAP-004`) | `CAP-004` tests |
| A spreadsheet formula in an exported file | `ENG-028` writes it as text | Its vectors |
| A dependency turned bad | Exact pins, committed lock, allow-list of packages, permission snapshot, one network door | §2, §7 |
| A real statement committed to the public repository | `samples/` is ignored, test files are invented, and a check refuses spreadsheets, databases and images outside the listed test folders | Build server |

**Not defended:** a rooted or jailbroken phone, someone who knows the phone's code, and malware with accessibility
rights. The privacy page says so in one sentence. It says one thing more: the words of the reminders that wait are kept
by the phone and not in the encrypted database, because the phone shows them while the app is closed. On Android they sit
in the private preferences of the app [Verified: read in the source of the package], which other apps cannot read. At most
48 of them wait (`ENG-012` rule 6), without an amount when the user chose so or hid the amounts, and `TRU-006` erases
them. The checklist for the release review is OWASP MASVS.

### 10.2 A year in a minute

The usual tests take one rule at a time. The risk in this app is in the seams: a rate that arrives late, a bill paid
weeks after its day, a trip across time zones, money that left one account and has not reached the other. So next to
them runs one **simulated household**.

- One invented person living between Lille and Tunis: a euro and a dinar account, cash in both, a salary, eleven
  recurring charges of which two are in dollars, a small income beside the salary, a transfer that comes back each month
  and one that takes two days, two imports, a cancelled trial,
  a price rise, a bill forgotten for two weeks, a repaid loan to a friend. Receipts join them with WPK-017.
- A script of 400 days, replayed day by day through the real engines and the real database with a clock the test
  controls, including two clock changes, a week with no network, a phone restart and a move of +1 hour.
- After **every** simulated day: the invariants of [02-data-model.md](02-data-model.md) §1.3, no figure without a
  drill-down, no more than three new suggestions a week besides those with a near date (`ENG-018`), no reminder among
  the nearest 48 wanted and not scheduled, no currency summed with another.
- The dates, amounts and order can be reshuffled from a seed. A failure prints the seed, so it can be replayed:
  `HOUSEHOLD_SEED=<seed> flutter test test/household/household_test.dart`, in `app`.
- The person keeps their own books, and works out their own estimates from the rates that the phone has. What the app
  says is compared with those books: every entry, every balance, the month, the limit, each date and what paid it, and,
  worked out again on paper, what can be spent and the balance of each of the 45 days ahead. The reminder of a limit
  that will not last rings once a month, on the first morning that the budget says so, and in no other month. The daily
  look itself is seen to fail when the two are made to disagree (`every_day_test.dart`).
- The same household, frozen at day 90 and day 400, is the sample data for screenshots and for trying the app without
  real money. The speed tests need 20,000 transactions (`NFR-001`), so they use the same script repeated over as many
  years as that takes. No real export is ever needed to test.

### 10.3 Test layers

| Layer | What | Runs |
|---|---|---|
| Vectors | Every test vector of [03-engines.md](03-engines.md), named `eng_nnn_v_n`. A script lists the vectors and fails when one has no test | Every change |
| Properties | Splits always add up; parse then format returns the same amount; the order of imports does not change the ledger | Every change |
| Migrations | §5.3 | Every change |
| Guards | The table below | Every change |
| Household | §10.2: 400 days with a fixed seed on every change, 50 new seeds every night on `master` (`household.yml`) | Both |
| Speed | `NFR-001` and `NFR-006` with 20,000 entries. The computer is asked for a part of what a phone may take, so that a slow query is seen the day it is written | Every change |
| Screens | Every screen in French, English and a right-to-left test locale with longer texts, on a 320-point phone, at normal and double text size: no overflow and no cut word. Contrast, tap sizes and spoken names in both themes. The list of screens is `app/test/ui/screens.dart` | Every change |
| On an Android emulator | The release starts on Android 7.0, 16 and 17 with the system's own key storage; its database is unreadable without the key. On 7.0 and 16 it opens again after a restart, the daily task runs with the app closed, and a lost key leads to the recovery screen; on 17 the emulator stops there, and the check says so: `tool/start_on_emulator` | Every push |
| On an Android phone | Encryption, reminders with the app closed, capture after a restart, restore of a backup | Before each milestone |
| On an iPhone | `VER-008` and `VER-014` | After step 1 (`DCN-029`) |

Each guardrail has one named test. The work package that writes it is in [07-delivery.md](07-delivery.md) §2.

| Test | Guardrail | Test | Guardrail |
|---|---|---|---|
| `guard_no_free_digits` | GRD-001 | `guard_weekly_cap` | GRD-009 |
| `guard_no_provider_names` | GRD-002 | `guard_type_switch` | GRD-010 |
| `guard_no_fx_timing` | GRD-003 | `guard_no_network` | GRD-011 |
| `guard_wording` | GRD-004 | `guard_estimate_labels` | GRD-012 |
| `guard_basis_declared` | GRD-005 | `guard_tone` | GRD-013 |
| `guard_min_data` | GRD-006 | `guard_jurisdiction_scope` | GRD-014 |
| `guard_verified_wording` | GRD-007 | `guard_no_paid_service` | GRD-015 |
| `guard_discretionary_only` | GRD-008 | `guard_history_inert` | GRD-016 |

A guard that never failed proves nothing. Each one ships with a deliberate violation in its test files, and the build
requires the guard to reject it. One test runs every check of `tool/` in a copy of the repository with a violation in
each place it reads, and requires each to stop the build.

## 11. Build and release

1. `tool/setup` and `tool/check` are the only two commands a newcomer needs: the first installs, the second runs what
   the build server runs.
2. The build server is the hosted one of the public repository, which is free for public repositories on Linux and
   macOS [Verified: GitHub's billing page, 2026-12-21]. Every change runs formatting, lint, tests,
   `tools/spec_lint.py` and an Android build. The iPhone build runs on a macOS machine for changes that touch native
   code, and every night. It is unsigned, so it needs no Apple account: Flutter's `--no-codesign` skips the signing
   [Verified: it passes since 2026-12-22].
3. The first build downloads the encrypted SQLite library from its publisher's release page and checks it against a
   fingerprint inside the package [Verified: read in its source]. The build needs the network; the app does not.
4. Android installs from a signed package (`DCN-020`). The signing key is kept off the repository, in two places the
   user controls. Losing it, or its password, means no update can be installed over the existing app. The user makes it once, with
   `tool/make_signing_key`: it asks for a password that nobody else sees, never replaces a key, and tells the two fingerprints
   that Google asks for. From then on the build is the real app: it installs beside a test version (`.nokey`), and a backup
   brings the data over.
5. Nothing is installed on an iPhone during step 1 (`DCN-029`). For later: a free Apple account signs an app for **7
   days**, after which it must be installed again from a Mac, for at most 3 apps [Verified: Apple's membership page,
   2026-12-21]. A paid membership removes the limit and costs money each year, against `DCN-021` as written. The user
   chooses after step 1.

## 12. Fallbacks

What happens when a part does not hold. The first two are decided by the stack proof, before any feature work
(`FND-007`).

| Part | Sign that it failed | Next step |
|---|---|---|
| Encrypted database through the sqlite3 build hook | No cipher active on a phone, or a broken build on one platform | Same package with `source: sqlcipher`: same code, other cipher name. Then sqflite_sqlcipher under drift, after checking that it is still maintained |
| Flutter with drift as a whole | Database, daily task and notification cannot work together on an Android phone after the hours of `WPK-002` | Expo with op-sqlite (research 06, D1). The engines are specified by rules and vectors, so the spec survives a change of language; the hours do not |
| workmanager | No daily run on Android over 5 days | Android's own scheduler through a small channel. The app stays correct meanwhile (§8 rule 1) |
| Exact reminders | Reminders late by more than 15 minutes on the user's phone | Ask the user to exempt the app from battery saving. Then the alarm-clock mode, which shows an icon in the status bar |
| Our capture service | Text of the user's bank app hidden or cut | File import and receipts carry the load. Capture stays off for that bank |
| Receipt reader | Fewer than 14 totals right out of 20, or no way to add it that keeps the iPhone build passing | A larger Tesseract language file, then the photo attached to quick add with no reading |
| The rate service | No answer for 7 days | The two adapters of §7 |
| flutter_secure_storage | Key unreadable after a system update | The recovery screen of §5.2, then a restore |
