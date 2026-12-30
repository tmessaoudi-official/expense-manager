import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the phone does with screenshots of the app.
enum Screenshots {
  /// Blocked while the user hides the amounts.
  asAsked,

  /// Blocked whatever the user asks: before Android 13 the same switch hides
  /// the app in the list of open apps.
  alwaysBlocked,

  /// An iPhone lets no app block them.
  neverBlocked,
}

/// Keeps the screen out of pictures (docs/spec/06-architecture.md §6.4).
abstract interface class ScreenPrivacy {
  Future<Screenshots> get screenshots;

  /// Does nothing where the phone decides.
  Future<void> blockScreenshots({required bool isOn});
}

final screenPrivacyProvider = Provider<ScreenPrivacy>(
  (ref) => const PhoneScreen(),
);

final class PhoneScreen implements ScreenPrivacy {
  const new();

  static const channel = MethodChannel('expense_manager/screen');

  @override
  Future<Screenshots> get screenshots async {
    if (!Platform.isAndroid) return .neverBlocked;
    final isAlways = await channel.invokeMethod<bool>(
      'areScreenshotsAlwaysBlocked',
    );
    return isAlways! ? .alwaysBlocked : .asAsked;
  }

  @override
  Future<void> blockScreenshots({required bool isOn}) async {
    if (!Platform.isAndroid) return;
    await channel.invokeMethod<void>('blockScreenshots', isOn);
  }
}
