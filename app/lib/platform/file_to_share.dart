import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Gives one file to the app that the user picks: the sheet of the phone.
abstract interface class FileToShare {
  /// Ends once the sheet is closed. An iPad opens it at [from].
  Future<void> give(String name, Uint8List bytes, {required Rect from});
}

final fileToShareProvider = Provider<FileToShare>(
  (ref) => const PhoneFileToShare(),
);

final class PhoneFileToShare implements FileToShare {
  const new();

  @override
  Future<void> give(String name, Uint8List bytes, {required Rect from}) async {
    final folder = await (await getTemporaryDirectory()).createTemp('share');
    try {
      final file = File('${folder.path}/$name');
      await file.writeAsBytes(bytes, flush: true);
      // The package makes a copy for the other app, in the same temporary
      // files: that app may read it later, so it goes at the next start, with
      // whatever else is there.
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/zip')],
          sharePositionOrigin: from,
        ),
      );
    } finally {
      await folder.delete(recursive: true);
    }
  }
}
