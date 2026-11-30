import 'dart:ui';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends uncaught Flutter and platform errors to Crashlytics (#18).
/// Crashlytics does not support web, so it is skipped there.
void setUpCrashReporting() {
  if (kIsWeb) return;
  final c = FirebaseCrashlytics.instance;
  FlutterError.onError = c.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    c.recordError(error, stack, fatal: true);
    return true;
  };
}

/// Debug only: crashes the app on purpose so the demo can show the report
/// arriving in the Crashlytics console.
void forceTestCrash() {
  if (kIsWeb) {
    throw UnsupportedError('Crashlytics test crash only works on Android or iOS');
  }
  FirebaseCrashlytics.instance.crash();
}
