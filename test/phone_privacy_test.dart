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

  test('Android: what other apps share comes in by one door', () {
    final manifest = code('app/android/app/src/main/AndroidManifest.xml');
    // Another one on the same ledger would open inside the app that shares.
    expect(manifest, contains('android:launchMode="singleTask"'));
    expect(manifest, isNot(contains('android.intent.action.VIEW')));
    expect(manifest, isNot(contains('SEND_MULTIPLE')));
    expect('android:mimeType'.allMatches(manifest), hasLength(3));
    final shared = code(
      'app/android/app/src/main/kotlin/io/github/tmessaoudiofficial/'
      'expense_manager/SharedFile.kt',
    );
    // A path, or a file of this app, is not taken from another one.
    expect(
      shared,
      contains(
        'if (file.scheme != ContentResolver.SCHEME_CONTENT) return false',
      ),
    );
    expect(shared, contains("substringAfterLast('@')"));
    expect(shared, contains('?.packageName != context.packageName'));
    // Read in memory, up to a limit: never written down, never by its name.
    expect(shared, contains('if (read.size() + length > largest) return null'));
    expect(shared, isNot(contains('java.io.File')));
    expect(shared, isNot(contains('DISPLAY_NAME')));
    // One that is refused is told, and one that never comes stops no other.
    expect(shared, contains('waiting.add(Shared(fileOf(intent)))'));
    expect(shared, contains('thread(name = "shared file")'));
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
