import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Feature flags fetched at runtime from Firebase Remote Config (#16).
class AppFlags {
  const AppFlags({this.winterTheme = false, this.showAiPromptCard = true});

  /// Seasonal winter colors.
  final bool winterTheme;

  /// Shows or hides the AI reflective prompt card on Home.
  final bool showAiPromptCard;

  static const winterThemeKey = 'winter_theme';
  static const showAiPromptCardKey = 'show_ai_prompt_card';

  /// Defaults used before the first fetch and when offline.
  static const defaults = <String, dynamic>{
    winterThemeKey: false,
    showAiPromptCardKey: true,
  };

  factory AppFlags.from(FirebaseRemoteConfig rc) => AppFlags(
        winterTheme: rc.getBool(winterThemeKey),
        showAiPromptCard: rc.getBool(showAiPromptCardKey),
      );
}

/// Fetches flags on start and listens for live updates, so a change in the
/// Firebase console shows up in the running app for the demo.
final appFlagsProvider = StreamProvider<AppFlags>((ref) async* {
  final rc = FirebaseRemoteConfig.instance;
  try {
    await rc.setDefaults(AppFlags.defaults);
    await rc.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      // Short interval so console changes show quickly during development.
      minimumFetchInterval: const Duration(minutes: 1),
    ));
    yield AppFlags.from(rc);
    await rc.fetchAndActivate();
  } catch (_) {
    // Offline or not configured: keep defaults.
  }
  yield AppFlags.from(rc);

  // Live updates (not supported on every platform, so failures are ignored).
  final updates = StreamController<AppFlags>();
  StreamSubscription? sub;
  try {
    sub = rc.onConfigUpdated.listen((_) async {
      await rc.activate();
      updates.add(AppFlags.from(rc));
    }, onError: (_) {});
  } catch (_) {}
  ref.onDispose(() {
    sub?.cancel();
    updates.close();
  });
  yield* updates.stream;
});
