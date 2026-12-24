import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../phone.dart';
import 'screens.dart';

/// Pictures of every screen, for a person to look at:
/// `PICTURES=/some/folder flutter test test/ui/pictures.dart`.
void main() {
  final folder = Platform.environment['PICTURES']!;
  for (final screen in screens) {
    for (final (name, language, brightness, phone, scale) in [
      ('french', TestLanguage.french, Brightness.light, ordinaryPhone, 1.0),
      ('english', TestLanguage.english, Brightness.dark, ordinaryPhone, 1.0),
      (
        'rightToLeft',
        TestLanguage.rightToLeft,
        Brightness.light,
        ordinaryPhone,
        1.0,
      ),
      ('sideways', TestLanguage.french, Brightness.light, sidewaysPhone, 1.0),
      ('larger', TestLanguage.french, Brightness.light, smallPhone, 1.3),
      ('largest', TestLanguage.french, Brightness.light, smallPhone, 2.0),
    ]) {
      testWidgets('${screen.name}, $name', (tester) async {
        await showScreen(
          tester,
          screen,
          language: language,
          brightness: brightness,
          phone: phone,
          textScale: scale,
        );
        final view = tester.binding.renderViews.single;
        final layer = view.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(Offset.zero & phone, pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = '${screen.name}-$name'.replaceAll(
            RegExp('[^a-zA-Z0-9]+'),
            '-',
          );
          File('$folder/$file.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    }
  }
}
