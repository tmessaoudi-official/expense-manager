import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_files.dart';

void main() {
  test('knows its passphrase, and opens nothing', () async {
    final key = await sharedKeyOf(backupWords, cost: cheap);
    final mark = PassphraseMark.of(key);
    expect(await PassphraseMark.fits(mark, backupWords), isTrue);
    expect(await PassphraseMark.fits(mark, '$backupWords '), isFalse);
    expect(await PassphraseMark.fits(mark, ''), isFalse);
    // Neither the key nor what would open a backup is in it.
    expect(SharedKey.read(mark)!.bytes, isNot(key.bytes));
    expect(await opensWith(SharedKey.read(mark)!, backupWords), isFalse);
    // A key does not pass for a mark.
    expect(await PassphraseMark.fits(key.write(), backupWords), isFalse);
  });

  test('none fits what cannot be read', () async {
    for (final mark in [null, '', '{}', 'x']) {
      expect(await PassphraseMark.fits(mark, backupWords), isFalse);
      expect(await PassphraseMark.fits(mark, ''), isFalse);
    }
  });
}
