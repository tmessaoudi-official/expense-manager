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
    for (final (language, brightness) in [
      (TestLanguage.french, Brightness.light),
      (TestLanguage.english, Brightness.dark),
      (TestLanguage.rightToLeft, Brightness.light),
    ]) {
      testWidgets('${screen.name}, ${language.name}', (tester) async {
        await showScreen(
          tester,
          screen,
          language: language,
          brightness: brightness,
        );
        final view = tester.binding.renderViews.single;
        final layer = view.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & ordinaryPhone,
            pixelRatio: 2,
          );
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final name = '${screen.name}-${language.name}'.replaceAll(
            RegExp('[^a-zA-Z]+'),
            '-',
          );
          File('$folder/$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    }
  }
}
