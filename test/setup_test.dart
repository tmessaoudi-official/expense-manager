/// Runs `tool/setup` and `.claude/cloud-setup.sh` themselves, with a Git and
/// a Flutter that only pretend.
library;

import 'dart:io';

import 'package:test/test.dart';

const _hook = '.claude/cloud-setup.sh';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('setup'));
  tearDown(() => folder.deleteSync(recursive: true));

  void script(String path, String text) {
    final file = File('${folder.path}/$path')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('#!/usr/bin/env bash\n$text');
    expect(Process.runSync('chmod', ['+x', file.path]).exitCode, 0);
  }

  void copy(String path) {
    File('${folder.path}/$path').parent.createSync(recursive: true);
    // Copied with its rights: a script that lost them would not run.
    expect(
      Process.runSync('cp', ['-p', path, '${folder.path}/$path']).exitCode,
      0,
    );
  }

  group('tool/setup', () {
    late String pinned;

    setUp(() {
      ['tool/setup', 'tool/env.sh', 'pubspec.yaml'].forEach(copy);
      pinned = RegExp('flutter_commit=(.*)')
          .firstMatch(File('tool/env.sh').readAsStringSync())![1]!;
      script(
        'fakes/git',
        r'''
case " $* " in
  *" clone "*)
    to=${!#}
    [ ! -e "$to" ] || exit 128 # as Git does with a folder that holds something
    mkdir -p "$to/.git" "$to/bin"
    [ -z "${CUT:-}" ] || kill -9 "$PPID" $$
    printf '#!/bin/sh\necho "flutter $*"\n' >"$to/bin/flutter"
    chmod +x "$to/bin/flutter" ;;
  *" rev-parse "*) echo PINNED ;;
esac
'''
            .replaceAll('PINNED', pinned),
      );
    });

    ProcessResult setup({bool cut = false, String slash = ''}) =>
        Process.runSync(
          '${folder.path}/tool/setup',
          const [],
          environment: {
            'PATH': '${folder.path}/fakes:${Platform.environment['PATH']}',
            'EXPENSE_MANAGER_FLUTTER': '${folder.path}/cache/flutter$slash',
            'CUT': cut ? 'yes' : '',
          },
        );

    test('installs Flutter, and leaves an installed one alone', () {
      for (var run = 0; run < 2; run++) {
        final result = setup();
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(result.stdout, contains('flutter pub get --enforce-lockfile'));
      }
      expect(setup().stdout, isNot(contains('Downloading')));
    });

    test('starts again after a download that was cut', () {
      expect(setup(cut: true).exitCode, isNot(0));
      final again = setup();
      expect(again.exitCode, 0, reason: '${again.stderr}');
      expect(again.stdout, contains('flutter pub get --enforce-lockfile'));
    });

    test('takes a folder that is written with a slash at its end', () {
      final result = setup(slash: '/');
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(setup(slash: '/').stdout, isNot(contains('Downloading')));
    });

    test('names a folder that is not Flutter, and keeps it', () {
      final other = File('${folder.path}/cache/flutter/mine.txt')
        ..createSync(recursive: true);
      final result = setup();
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('is not a copy of Flutter'));
      expect(other.existsSync(), isTrue);
    });
  });

  group(_hook, () {
    ProcessResult start(Map<String, String> environment, {int ends = 0}) {
      copy(_hook);
      script('tool/setup', 'pwd >ran\nexit $ends\n');
      // Nothing is inherited: these tests also run inside a cloud session.
      return Process.runSync(
        '${folder.path}/$_hook',
        const [],
        environment: {'PATH': Platform.environment['PATH']!, ...environment},
        includeParentEnvironment: false,
      );
    }

    final ran = isA<File>().having((f) => f.existsSync(), 'ran', isTrue);
    File mark() => File('${folder.path}/ran');

    for (final elsewhere in [
      {'HOME': '/home/someone'},
      {'HOME': '/root'},
      {'HOME': '/home/someone', 'CLAUDE_CODE_REMOTE': 'true'},
      {'CLAUDE_CODE_REMOTE': 'true'},
    ]) {
      test('does nothing with $elsewhere', () {
        final result = start(elsewhere, ends: 1);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect('${result.stdout}${result.stderr}', isEmpty);
        expect(mark(), isNot(ran));
      });
    }

    const cloud = {'HOME': '/root', 'CLAUDE_CODE_REMOTE': 'true'};

    test('installs in the cloud, from the root of the project', () {
      final result = start(cloud);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains('expense-manager: Flutter is ready'));
      expect(
        mark().readAsStringSync().trim(),
        folder.resolveSymbolicLinksSync(),
      );
    });

    test('says that it failed', () {
      final result = start(cloud, ends: 3);
      expect(result.exitCode, 1);
      expect(result.stdout, contains('tool/setup failed'));
      expect(result.stdout, isNot(contains('is ready')));
    });
  });
}
