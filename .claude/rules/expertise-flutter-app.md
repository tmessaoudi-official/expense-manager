---
paths:
  - "app/lib/**"
---

# Flutter app engineering for expense-manager (Flutter 3.50.3, Riverpod 3.5, drift 2.36)

## How an expert thinks here
- The ledger is the truth. A screen is only a view of it, and may be thrown away at any moment.
- Every `await` is a hole. The user, another fetch, a pop, or the system can act inside it.
- Android may kill the process between any two writes. What must hold together is one transaction.
- A value read from a stream before a save is old when the save runs. Decide again inside the write.
- "The rates came in" is not an event to catch once. It is a state to repair at every start.
- What the form shows is what is saved. A hidden field that still counts is wrong money.
- A failure is said where the user is now, not on a screen that has closed.

## Rules
1. A write that two steps must share is one `transaction`; every statement in it is awaited.
   [Source: https://drift.simonbinder.eu/dart_api/transactions/, opened 2026-12-23]
   Here: keeping rates and settling the entries that wait for them; typing a rate and settling.
2. A cached process can be killed at any time, and `onDestroy` may never come. No step may wait for "later".
   [Source: https://developer.android.com/guide/components/activities/process-lifecycle, opened 2026-12-23]
   Here: work left half done is found and finished at the next start, by reading the data, not a flag in memory.
3. From Android 13 a cached app may get no time at all: a fetch can stop anywhere. [Source: same page]
4. One `FocusNode` for one widget. Two widgets on a node "will fight", and text goes to the wrong field.
   [Source: https://docs.flutter.dev/ui/interactivity/focus, opened 2026-12-23]
5. No `BuildContext` after an `await` unless it is known to be mounted. Read messenger and texts before.
   [Source: https://dart.dev/tools/linter-rules/use_build_context_synchronously, opened 2026-12-23]
6. A disposed Riverpod `Ref` throws. Read store, clock and change maker before the first `await`.
   [Source: https://riverpod.dev/docs/whats_new, opened 2026-12-23]
7. Riverpod 3 retries a failed provider up to 10 times unless `retry` says no. A ledger error is shown at once.
   [Source: https://riverpod.dev/docs/whats_new, opened 2026-12-23]
8. Riverpod 3 pauses providers of a screen that is not visible, and filters equal values with `==`.
   [Source: https://riverpod.dev/docs/whats_new, opened 2026-12-23]
9. A drift stream runs its whole query again at each change of its tables. It returns few rows.
   [Source: https://drift.simonbinder.eu/dart_api/streams/, opened 2026-12-23]
10. 16 ms for a frame at 60 Hz, 8 ms at 120 Hz. Long lists use a lazy builder; heavy work stays out of `build`.
    [Source: https://docs.flutter.dev/perf/best-practices, opened 2026-12-23]
11. Work longer than the gap between two frames leaves the main isolate; decoding large JSON is the usual case.
    [Source: https://docs.flutter.dev/perf/isolates, opened 2026-12-23]
12. SQLite has one writer at a time, even in WAL mode. A long write holds up every save. [Source:
    https://sqlite.org/wal.html, opened 2026-12-23]
13. `http` turns `SocketException` and `HttpException` into `ClientException`, and nothing else: a TLS failure
    comes out as it is. [Source: http 1.7.0, lib/src/io_client.dart, end of `send`, read 2026-12-23]
14. `.timeout` on a request does not stop it. Stopping needs an abort trigger.
    [Source: https://pub.dev/packages/http, opened 2026-12-23]
15. `break` in a loop inside a `switch` needs a label to leave the loop.
    [Source: https://dart.dev/language/loops, opened 2026-12-23, for the label; the `switch` case was run here]
16. `PopScope` guards a pop. Another way out of a form (replace, remove) must ask by itself.
    [Unverified: the page does not name the other ways; run here with `pushReplacement`]
17. The rate service limits abuse but has no daily cap, and answers 422 to a currency it does not know.
    [Source: https://frankfurter.dev/, opened 2026-12-23]
18. An error state names what failed. A disabled button without a word is a hidden error (05 §1, "Four states").

## Classic failures
- Two dependent writes in two transactions: killed or failed in between, the second never happens.
- A record written from a snapshot, after the event that would have corrected it.
- A "needs work" test on a date or a flag that a correction does not move.
- A field that is hidden when the form changes, and still saved.
- An error caught by a net that also skips the good work already done.
- A retry that asks every question again, one timeout after the other.

## What counts as evidence
- A test that fails for the stated reason, with the amount in minor units before and after.
- For a race: the two real classes run together, and the state still wrong at the next start.
- For speed: milliseconds on 20,000 entries in an encrypted file, and the longest block of the main isolate.
- For a test: break the condition in the code, and see a named test go red.

## Review lens
1. What if the app dies after this line? Who finishes the work, and from what data?
2. What did this save read before it began, and can that have changed?
3. Does the form show every amount it will write?
4. If the user corrects what they typed, does every figure made from it follow?
5. Where is the failure said when the form is already closed?
6. How many rows does one change read again at 20,000 entries?
