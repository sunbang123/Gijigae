import 'package:flutter/foundation.dart';

/// Controls whether the local operator *demo UI* is visible.
///
/// This is not an authorization boundary. Real Gemini access is always decided
/// by the server after administrator authentication.
abstract final class AdminDemoAccess {
  static const bool releaseOptIn = bool.fromEnvironment(
    'GIJIGAE_ADMIN_DEMO',
    defaultValue: false,
  );

  static bool get isEnabled =>
      enabledFor(debugMode: kDebugMode, releaseFlag: releaseOptIn);

  @visibleForTesting
  static bool enabledFor({
    required bool debugMode,
    required bool releaseFlag,
  }) => debugMode || releaseFlag;
}
