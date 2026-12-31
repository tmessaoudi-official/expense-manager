/// Runs `tool/make_signing_key` itself, with a keytool that only pretends, then
/// with the real one where Java is installed.
library;

import 'dart:io';

import 'package:test/test.dart';

const _words = r'Pass=word:#with\all';

void main() {
  late Directory folder;
  late File key;
  late File properties;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('key');
    key = File('${folder.path}/data/expense-manager/signing-key.keystore');
    properties = File('${folder.path}/repo/app/android/key.properties');
    for (final path in [
      'tool/make_signing_key',
      'app/android/app/build.gradle.kts',
    ]) {
      final to = File('${folder.path}/repo/$path')
        ..parent.createSync(recursive: true);
      // Copied with its rights: a script that lost them would not run.
      expect(Process.runSync('cp', ['-p', path, to.path]).exitCode, 0);
    }
  });
  tearDown(() => folder.deleteSync(recursive: true));

  void pretend() {
    final fake = File('${folder.path}/fakes/keytool')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(r'''
#!/usr/bin/env bash
echo "$*" >>"$LOG"
all=$*
case " $* " in *" ${FAILS:-nothing} "*) exit 1 ;; esac
while [ $# -gt 0 ]; do
  case "$1" in
    -genkeypair) make=yes ;;
    -keystore) file=$2 ;;
    -storepass:env) password=${!2} ;;
  esac
  shift
done
# Another run is faster, or a key of another name is there.
[ -z "${make:-}" ] || [ -z "$FIRST" ] || printf theirs >"$FIRST"
[ -z "$OTHER" ] || [[ $all == *genkeypair* || $all != *"-alias expense-manager"* ]] || exit 1
[ -z "${make:-}" ] || printf %s "$password" >"$file"
[ "$(cat "$file")" = "$password" ] || exit 1
echo "	 SHA1: AA:BB"
echo "	 SHA256: CC:DD"
''');
    expect(Process.runSync('chmod', ['+x', fake.path]).exitCode, 0);
  }

  Map<String, String> environment({
    bool isReal = false,
    String fails = '',
    bool isBeaten = false,
    bool isOther = false,
  }) => {
    if (!isReal) 'PATH': '${folder.path}/fakes:${Platform.environment['PATH']}',
    if (!isReal) 'JAVA_HOME': '',
    'XDG_DATA_HOME': '${folder.path}/data',
    'LOG': '${folder.path}/log',
    'FAILS': fails,
    'FIRST': isBeaten ? key.path : '',
    'OTHER': isOther ? 'yes' : '',
  };

  /// Types [lines] as the user would.
  Future<({int code, String said})> run(
    List<String> lines, {
    bool isReal = false,
    String fails = '',
    bool isBeaten = false,
    bool isOther = false,
  }) async {
    if (!isReal) {
      pretend();
    }
    final process = await Process.start(
      '${folder.path}/repo/tool/make_signing_key',
      const [],
      environment: environment(
        isReal: isReal,
        fails: fails,
        isBeaten: isBeaten,
        isOther: isOther,
      ),
    );
    lines.forEach(process.stdin.writeln);
    try {
      await process.stdin.close();
    } on SocketException catch (error) {
      // It refused before it read what was typed: a pipe that nobody reads.
      if (error.osError?.errorCode != 32) rethrow;
    }
    final said = await Future.wait([
      process.stdout.transform(systemEncoding.decoder).join(),
      process.stderr.transform(systemEncoding.decoder).join(),
    ]);
    return (code: await process.exitCode, said: said.join());
  }

  String rights(FileSystemEntity of) => of.statSync().modeString();

  List<String> left() => [
    if (key.parent.existsSync())
      for (final file in key.parent.listSync()) file.path,
    for (final file in properties.parent.listSync())
      if (file is File) file.path,
  ];

  test('makes the key and tells the build where it is', () async {
    final result = await run([_words, _words]);
    expect(result.code, 0, reason: result.said);
    expect(left(), [key.path, properties.path]);
    expect(properties.readAsLinesSync(), [
      'storeFile=${key.path}',
      r'storePassword=Pass=word:#with\\all',
      'keyAlias=expense-manager',
      r'keyPassword=Pass=word:#with\\all',
    ]);
    expect(result.said, contains('AA:BB'));
    expect(
      result.said,
      contains('io.github.tmessaoudiofficial.expense_manager'),
    );
  });

  test('keeps the password to itself, and the files to the user', () async {
    final result = await run([_words, _words]);
    expect(result.said, isNot(contains(_words)));
    final asked = File('${folder.path}/log').readAsStringSync();
    expect(asked, contains('-genkeypair'));
    expect(asked, isNot(contains(_words)));
    expect(rights(key.parent), 'rwx------');
    expect(rights(key), 'rw-------');
    expect(rights(properties), 'rw-------');
  });

  test('says first what to do with a key that was made before', () async {
    final result = await run([]);
    expect(result.said, contains('made one before'));
    expect(
      result.said.indexOf(key.path),
      lessThan(result.said.indexOf('Password: ')),
    );
  });

  test('says that the file and the password are both needed', () async {
    final result = await run([_words, _words]);
    expect(result.said, contains('lose either'));
  });

  test('a file for the build is whole, or is not there', () async {
    // Printing it fails, as on a full disk.
    final script = File('${folder.path}/repo/tool/make_signing_key');
    final whole = script.readAsStringSync();
    final cut = whole.replaceFirst("printf 'storeFile", "false 'storeFile");
    expect(cut, isNot(whole));
    script.writeAsStringSync(cut);
    expect((await run([_words, _words])).code, isNot(0));
    expect(left(), [key.path]);

    script.writeAsStringSync(whole);
    final again = await run([_words]);
    expect(again.code, 0, reason: again.said);
    expect(properties.readAsLinesSync(), hasLength(4));
  });

  test('never takes the place of a key or a file made meanwhile', () async {
    expect((await run([_words, _words], isBeaten: true)).code, isNot(0));
    expect(key.readAsStringSync(), 'theirs');
    expect(left(), [key.path]);

    key.deleteSync();
    // To nowhere: it is there, though nothing can be read.
    final link = Link(properties.path)..createSync('${folder.path}/nowhere');
    expect((await run([_words, _words])).code, isNot(0));
    expect(link.targetSync(), '${folder.path}/nowhere');
  });

  test('refuses a key the build would not find', () async {
    await run([_words, _words]);
    properties.deleteSync();
    final result = await run([_words], isOther: true);
    expect(result.code, isNot(0));
    expect(result.said, contains('"expense-manager"'));
    expect(properties.existsSync(), isFalse);
  });

  test('shows nothing of what is typed in a terminal, then shows again', () {
    pretend();
    for (final (typed, last) in [
      // Stopped with Ctrl+C.
      ([_words, '\x03'], ''),
      // Ctrl+Z first: a shell that goes on would show what is typed.
      (['\x1a$_words', _words], 'Done'),
    ]) {
      final result = Process.runSync('python3', [
        '-c',
        r'''
import os, pty, sys, termios
pid, screen = pty.fork()
if pid == 0:
    # In a shell, as the user has it: alone, nothing can be suspended.
    os.execvp('bash', ['bash', '--norc', '-i', '-c', '"$0"; true', sys.argv[1]])
said = b''
def until(word):
    global said
    while word not in said:
        said += os.read(screen, 1024)
until(b'Password: ')
os.write(screen, sys.argv[2].encode() + b'\n')
until(b'again: ')
os.write(screen, sys.argv[3].encode() + b'\n')
try:
    while True: said += os.read(screen, 1024)
except OSError: pass
os.waitpid(pid, 0)
print(said.decode())
print('shows again:', bool(termios.tcgetattr(screen)[3] & termios.ECHO))
''',
        '${folder.path}/repo/tool/make_signing_key',
        ...typed,
      ], environment: environment());
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains(last));
      expect(result.stdout, isNot(contains(_words)));
      expect(result.stdout, contains('shows again: True'));
      if (last.isEmpty) expect(left(), isEmpty);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a second run tells it all again, and changes nothing', () async {
    await run([_words, _words]);
    final before = [key.readAsStringSync(), properties.readAsStringSync()];
    final again = await run([_words]);
    expect(again.code, 0, reason: again.said);
    expect(again.said, contains('AA:BB'));
    expect(again.said, contains(key.path));
    final wrong = await run(['Another-password']);
    expect(wrong.code, isNot(0));
    expect(wrong.said, contains(r'(there, \\ stands for one \)'));
    expect(wrong.said, contains(properties.path));
    expect([key.readAsStringSync(), properties.readAsStringSync()], before);
    expect(left(), [key.path, properties.path]);
  });

  test('makes no other key when the one of the build is missing', () async {
    await run([_words, _words]);
    key.deleteSync();
    final result = await run([_words, _words]);
    expect(result.code, isNot(0));
    expect(result.said, contains('Put your copy back'));
    expect(left(), [properties.path]);
  });

  test('uses a key that is there, with its own password only', () async {
    await run([_words, _words]);
    final before = key.readAsStringSync();
    final told = properties.readAsStringSync();
    properties.deleteSync();

    final wrong = await run(['Another-password']);
    expect(wrong.code, isNot(0));
    expect(properties.existsSync(), isFalse);

    final right = await run([_words]);
    expect(right.code, 0, reason: right.said);
    expect(properties.readAsStringSync(), told);
    expect(key.readAsStringSync(), before);
  });

  test(
    'refuses a password that would fail later, and leaves nothing',
    () async {
      for (final (lines, why) in [
        (['Short-one', 'Short-one'], '12'),
        (['Un-mot-de-passé', 'Un-mot-de-passé'], 'accent'),
        (['with a space in', 'with a space in'], 'space'),
        ([_words, '$_words.'], 'not the same'),
        ([_words], 'own terminal'),
        (<String>[], 'own terminal'),
      ]) {
        final result = await run(lines);
        expect(result.code, isNot(0), reason: '$lines');
        expect(result.said, contains(why));
        expect(left(), isEmpty, reason: '$lines');
      }
    },
  );

  test('leaves nothing half made', () async {
    for (final step in ['-genkeypair', '-list']) {
      final result = await run([_words, _words], fails: step);
      expect(result.code, isNot(0), reason: step);
      expect(left(), isEmpty, reason: step);
    }
  });

  test(
    'the real keytool makes a key that opens',
    () async {
      final result = await run([_words, _words], isReal: true);
      expect(result.code, 0, reason: result.said);
      expect(result.said, matches(RegExp('SHA-1 +([0-9A-F]{2}:){19}')));
      expect(result.said, isNot(contains(_words)));
      properties.deleteSync();
      expect((await run([_words], isReal: true)).code, 0);
      properties.deleteSync();
      expect((await run(['Another-password'], isReal: true)).code, isNot(0));
    },
    // A key of 4096 bits took 24 seconds on a busy machine.
    timeout: const Timeout(Duration(minutes: 3)),
    skip: _hasKeytool ? null : 'Java is not installed here',
  );
}

final bool _hasKeytool = () {
  final home = Platform.environment['JAVA_HOME'] ?? '';
  final found = Process.runSync('bash', [
    '-c',
    r'command -v "${0:+$0/bin/}keytool"',
    home,
  ]);
  return found.exitCode == 0;
}();
