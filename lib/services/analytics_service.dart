import 'package:firebase_analytics/firebase_analytics.dart';

/// Custom Analytics events for the funnel sign up -> first mood -> first entry
/// (#17). Only counts and categories are sent, never journal text or notes.
class Analytics {
  Analytics._();
  static final _a = FirebaseAnalytics.instance;

  static Future<void> _log(String name, [Map<String, Object>? params]) async {
    try {
      await _a.logEvent(name: name, parameters: params);
    } catch (_) {
      // Analytics must never break the app.
    }
  }

  static Future<void> signUp() async {
    try {
      await _a.logSignUp(signUpMethod: 'email');
    } catch (_) {}
  }

  static Future<void> login(String method) async {
    try {
      await _a.logLogin(loginMethod: method);
    } catch (_) {}
  }

  static Future<void> moodLogged({required int score, required int tagCount, required bool update}) =>
      _log('mood_logged', {'score': score, 'tag_count': tagCount, 'is_update': update ? 1 : 0});

  static Future<void> entryCreated() => _log('entry_created');

  static Future<void> promptShown({required String kind, required String category}) =>
      _log('prompt_shown', {'kind': kind, 'category': category});

  static Future<void> promptRated({required String category, required bool helpful}) =>
      _log('prompt_rated', {'category': category, 'helpful': helpful ? 1 : 0});

  static Future<void> resourceOpened(String id) => _log('resource_opened', {'resource_id': id});
}
