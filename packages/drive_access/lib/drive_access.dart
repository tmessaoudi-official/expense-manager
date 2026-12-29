/// The way to a token of Google Drive (docs/spec/06-architecture.md §7). It is
/// a plugin, and not code of the app's own page, because the daily task runs in
/// an engine that knows only plugins. It opens no connection itself: Google's
/// services on the phone do.
library;

import 'package:flutter/services.dart';

/// What the phone answered in the place of a token.
enum DriveAccessProblem {
  /// The user has to say yes on a page of Google first, or said no.
  needsUser,

  /// Google's services do not answer now.
  unavailable,

  /// They are not on this phone, are switched off, or are too old.
  noServices,
}

final class DriveAccessRefused implements Exception {
  const new(this.problem);

  final DriveAccessProblem problem;

  @override
  String toString() => 'Drive access refused: ${problem.name}';
}

/// Asks for the files that the app itself put on Drive, and for nothing else.
/// Every method throws [DriveAccessRefused] when it has no token to give.
abstract interface class DriveAccess {
  /// Lets the user pick an account, and gives a token for it. It shows a page
  /// of Google when it has to.
  Future<String> connect();

  /// A token for [account]. It never shows anything.
  Future<String> token(String account);

  /// This [token] was refused: the next one is another.
  Future<void> forget(String token);

  /// The maker and the model of the phone.
  Future<String> phone();
}

/// The one of Android.
final class PhoneDriveAccess implements DriveAccess {
  const new();

  static const _channel = MethodChannel('drive_access');

  @override
  Future<String> connect() => _ask('connect');

  @override
  Future<String> token(String account) => _ask('token', account);

  @override
  Future<void> forget(String token) async {
    try {
      await _channel.invokeMethod<void>('forget', token);
    } on PlatformException {
      // It ends by itself within the hour.
    } on MissingPluginException {
      // There was no token to forget.
    }
  }

  @override
  Future<String> phone() => _ask('phone');

  Future<String> _ask(String method, [String? argument]) async {
    try {
      final answer = await _channel.invokeMethod<String>(method, argument);
      if (answer != null && answer.isNotEmpty) return answer;
    } on PlatformException catch (error) {
      throw DriveAccessRefused(switch (error.code) {
        'needs_user' => .needsUser,
        'no_services' => .noServices,
        _ => .unavailable,
      });
    } on MissingPluginException {
      // An iPhone, for now.
    }
    throw const DriveAccessRefused(.unavailable);
  }
}
