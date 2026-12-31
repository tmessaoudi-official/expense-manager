import 'dart:io';

import 'package:test/test.dart';

/// `TRU-001` acceptance 1, before a phone is asked (`VER-003`): what hides the
/// app in the task switcher is there, and depends on nothing.
void main() {
  String code(String path) =>
      File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');

  test('Android: before anything is drawn, on each version', () {
    final activity = code(
      'app/android/app/src/main/kotlin/io/github/tmessaoudiofficial/'
      'expense_manager/MainActivity.kt',
    );
    expect(
      activity,
      contains(
        'if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) { '
        'setRecentsScreenshotEnabled(false) } else { '
        'window.addFlags(WindowManager.LayoutParams.FLAG_SECURE) } '
        'super.onCreate(savedInstanceState)',
      ),
    );
    // The flag goes away on a phone that has the other switch, and there only.
    expect('clearFlags'.allMatches(activity), hasLength(1));
    expect(
      activity,
      contains(
        '"blockScreenshots" -> { '
        'if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) { '
        'if (call.arguments == true) { '
        'window.addFlags(WindowManager.LayoutParams.FLAG_SECURE) } else { '
        'window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE) } } '
        'result.success(null) }',
      ),
    );
    // The question for a finger opens in such an activity only.
    expect(
      activity,
      contains('class MainActivity : FlutterFragmentActivity()'),
    );
  });

  test('iPhone: covered from the moment it leaves the front', () {
    final scene = code('app/ios/Runner/SceneDelegate.swift');
    expect(scene, contains('sceneWillResignActive'));
    expect(scene, contains('window.addSubview(cover)'));
    expect(scene, contains('sceneDidBecomeActive'));
    expect(code('app/ios/Runner/Info.plist'), contains('NSFaceIDUsageDesc'));
  });

  test('iPhone: says why it asks for the camera and the photos', () {
    // Without these words, it closes the app that asks.
    final asks = code('app/ios/Runner/Info.plist');
    expect(asks, contains('NSCameraUsageDescription'));
    expect(asks, contains('NSPhotoLibraryUsageDescription'));
  });
}
