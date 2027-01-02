/// Runs `tool/start_on_emulator` itself against an Android that only pretends:
/// what the build server proves rests on where that script stops.
library;

import 'dart:io';

import 'package:test/test.dart';

const _app = 'some.app';

/// Answers like the `adb` of a phone on which all goes well. `FAULT` names the
/// one thing that does not. Every question is kept in the file `asked`.
const _adb = r'''
#!/bin/sh
cd "$PHONE"
echo "$*" >>asked
case "$*" in
  "shell id -u") echo 0 ;;
  "shell getprop"*) echo "$LEVEL" ;;
  "shell am force-stop "*) rm -f shared ;;
  *android.intent.action.SEND*) touch shared ;;
  "exec-out cat "*ledger.db)
    if [ "$FAULT" = clear ]; then printf 'SQLite format 3\000and more'; else printf 'sixteen bytes or more of noise'; fi ;;
  "shell uiautomator dump "*)
    if [ "$FAULT" = stuck ] && [ "$(grep -c "am start" asked)" -gt 1 ]; then exit 1
    elif [ "$FAULT" = blank ]; then echo "nothing" >screen
    elif [ "$FAULT" = slowphone ] && ! grep -q "^shell input tap 159 382$" asked; then
      echo "<node text=\"System UI isn't responding\" $BUTTONS" >screen
    elif [ "$FAULT" = slowapp ]; then
      echo "<node text=\"some.app isn't responding\" $BUTTONS" >screen
    elif [ -e shared ] && [ "$FAULT" != unshared ]; then echo "Add an account first" >screen
    elif [ -e keyless ]; then echo "Your data does not open" >screen
    else echo "Add an account to see what you can spend." >screen; fi ;;
  "shell rm -f /sdcard/screen.xml") rm -f screen ;;
  "shell cat /sdcard/screen.xml") cat screen ;;
  "shell rm -r "*shared_prefs) touch keyless ;;
  "shell cat >"*scheduled_notifications.xml) cat >waiting ;;
  "shell cat "*scheduled_notifications.xml)
    if [ "$FAULT" = unread ]; then echo "<map />"
    elif [ "$FAULT" != kept ] && [ "$(grep -c "am start" asked)" -gt 1 ]; then
      echo '<string name="scheduled_notifications">[]</string>'
    else cat waiting; fi ;;
  "shell pidof "*)
    if [ "$FAULT" = gone ] || [ -e killed ]; then exit 1; fi
    echo 42 ;;
  "shell kill -9 "*) if [ "$FAULT" = gone ]; then exit 1; fi; touch killed ;;
  "shell ls "*ledger.db-wal) [ ! -e worked ] ;;
  "shell dumpsys jobscheduler") echo "  JOB #u0a99/7: abc some.app/androidx.work" ;;
  "shell su shell cmd jobscheduler run "*) touch worked ;;
  "logcat -c")
    if [ "$FAULT" = busylog ] ||
      { [ "$FAULT" = busyonce ] && [ "$(grep -c "^logcat -c$" asked)" -lt 3 ]; }; then
      echo "failed to clear the 'system' log" >&2
      exit 1
    fi ;;
  "logcat -d -v brief")
    if [ -e worked ]; then echo "I/WM: Worker result SUCCESS for dev.fluttercommunity.workmanager"; fi
    if [ "$FAULT" = crash ]; then
      echo "E/AndroidRuntime( 42): FATAL EXCEPTION: main"
      echo "E/AndroidRuntime( 42): Process: some.app, PID: 42"
    fi ;;
esac
''';

/// What Android shows under the name of what does not answer, as it was read
/// on the build server.
const _buttons =
    '/><node index="0" text="Close app" resource-id="android:id/aerr_close" '
    'bounds="[18,310][301,358]" /><node index="1" text="Wait" '
    'resource-id="android:id/aerr_wait" clickable="true" '
    'bounds="[18,358][301,406]" />';

void main() {
  late Directory folder;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('emulator');
    for (final path in [
      'tool/start_on_emulator',
      'tool/emulator.sh',
      'tool/env.sh',
      'pubspec.yaml',
    ]) {
      File('${folder.path}/$path').parent.createSync(recursive: true);
      Process.runSync('cp', ['-p', path, '${folder.path}/$path']);
    }
    Directory('${folder.path}/phone').createSync();
    const nothing = '#!/bin/sh\n';
    const bin = 'sdk/cmdline-tools/latest/bin';
    ({
      '$bin/sdkmanager': nothing,
      // Reads the "no" it is given: who does not breaks the pipe, now and then.
      '$bin/avdmanager': '#!/bin/sh\ncat >/dev/null\n',
      'sdk/emulator/emulator': nothing,
      'sdk/build-tools/1/aapt2': '#!/bin/sh\necho $_app\n',
      'sdk/platform-tools/adb': _adb,
      // Nothing here takes time, so nothing has to be waited for.
      'fakes/sleep': nothing,
    }).forEach((path, text) {
      final file = File('${folder.path}/$path')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(text);
      expect(Process.runSync('chmod', ['+x', file.path]).exitCode, 0);
    });
  });
  tearDown(() => folder.deleteSync(recursive: true));

  (int, String, String) start(String level, {String fault = ''}) {
    final run = Process.runSync(
      '${folder.path}/tool/start_on_emulator',
      [level, 'app.apk', 'picture.png'],
      environment: {
        'PATH': '${folder.path}/fakes:${Platform.environment['PATH']}',
        'ANDROID_HOME': '${folder.path}/sdk',
        'PHONE': '${folder.path}/phone',
        'LEVEL': level,
        'FAULT': fault,
        'BUTTONS': _buttons,
        'TMPDIR': folder.path,
      },
    );
    final asked = File('${folder.path}/phone/asked').readAsStringSync();
    return (run.exitCode, '${run.stdout}${run.stderr}', asked);
  }

  const leaves = 'KEYCODE_HOME';
  const task = 'jobscheduler run';
  const losesTheKey = 'shared_prefs';

  for (final level in ['24', '36']) {
    test('Android $level is asked everything', () {
      final (code, said, asked) = start(level);
      expect(code, 0, reason: said);
      expect('am start -W -n'.allMatches(asked), hasLength(4));
      // Once with the app closed, once with it open.
      expect('action.SEND'.allMatches(asked), hasLength(2));
      expect(said, contains('takes a PDF that another app shares'));
      expect(asked, allOf(contains(leaves), contains(task)));
      expect(asked, contains(losesTheKey));
      expect(said, contains('The app reads the reminders that wait'));
      expect(said, contains('The daily task ran with the app closed'));
      expect(said, isNot(contains('::warning')));
    });
  }

  for (final level in ['37.0', '37.2']) {
    test('Android $level stops while the app is in front, and says so', () {
      final (code, said, asked) = start(level);
      expect(code, 0, reason: said);
      expect('am start'.allMatches(asked), hasLength(1));
      expect(asked, isNot(contains(leaves)));
      expect(asked, isNot(contains(losesTheKey)));
      final warning = RegExp('^::warning.*', multiLine: true).stringMatch(said);
      expect(
        warning,
        allOf(
          contains('Android $level'),
          contains('second start'),
          contains('daily task'),
          contains('without a key'),
          contains('pictures'),
        ),
      );
    });
  }

  const faults = {
    'crash': 'The app failed',
    'gone': '',
    'clear': 'not encrypted',
    'blank': 'The screen never said',
  };
  for (final level in ['36', '37.0']) {
    test('Android $level that is slow is waited for, once it asks', () {
      final (code, said, asked) = start(level, fault: 'slowphone');
      expect(code, 0, reason: said);
      expect('input tap'.allMatches(asked), hasLength(1));
      expect(said, contains("Android's own screen was slow"));
    });
  }

  test('the app that is slow is a fault, and nobody waits for it', () {
    final (code, said, asked) = start('37.0', fault: 'slowapp');
    expect(code, isNot(0), reason: said);
    expect(asked, isNot(contains('input tap')));
    expect(said, contains('The screen never said'));
  });

  test('a log that is in use is asked for again, and not for ever', () {
    final (code, said, asked) = start('24', fault: 'busyonce');
    expect(code, 0, reason: said);
    expect('logcat -c'.allMatches(asked), hasLength(3));
    final (never, words, _) = start('24', fault: 'busylog');
    expect(never, isNot(0), reason: words);
    expect(words, contains('The log could not be cleared'));
  });

  test('a second start whose screen cannot be read is red', () {
    final (code, said, asked) = start('36', fault: 'stuck');
    expect(code, isNot(0), reason: said);
    expect('am start'.allMatches(asked), hasLength(2));
    expect(said, contains('The screen never said'));
  });

  for (final (fault, words) in [
    ('kept', 'A reminder that no ledger knows still waits'),
    ('unread', 'could not be read back'),
  ]) {
    test('reminders that are "$fault" are a fault', () {
      final (code, said, asked) = start('36', fault: fault);
      expect(code, isNot(0), reason: said);
      expect('am start'.allMatches(asked), hasLength(2));
      expect(said, contains(words));
    });
  }

  test('a shared PDF that the app does not take is a fault', () {
    final (code, said, _) = start('36', fault: 'unshared');
    expect(code, isNot(0), reason: said);
    expect(said, contains('The screen never said: Add an account first'));
  });

  for (final level in ['36', '37.2']) {
    faults.forEach((fault, words) {
      test('Android $level is red when the app is "$fault"', () {
        final (code, said, _) = start(level, fault: fault);
        expect(code, isNot(0), reason: said);
        expect(said, contains(words));
        expect(said, isNot(contains('::warning')));
      });
    });
  }
}
