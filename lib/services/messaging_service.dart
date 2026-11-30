import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../router.dart';

/// Push notifications with Firebase Cloud Messaging (#11).
/// Reminders are sent by a scheduled Cloud Function (#12) to each device
/// token saved in Firestore. The 'daily-checkin' topic is used for test
/// sends from the Firebase console. Web push is not set up, so web is skipped.
class MessagingService {
  MessagingService._();
  static const topic = 'daily-checkin';
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();
  static bool _started = false;

  static bool get supported => !kIsWeb;

  /// Asks for notification permission. Returns the device token, or null if
  /// the user declined or this platform is not supported.
  static Future<String?> enable() async {
    if (!supported) return null;
    final m = FirebaseMessaging.instance;
    final perm = await m.requestPermission();
    if (perm.authorizationStatus == AuthorizationStatus.denied) return null;
    await m.subscribeToTopic(topic);
    // register() reports the device id through onRegistered (replaces the
    // deprecated getToken). Listen first so the event is not missed.
    final registered = m.onRegistered.first.timeout(const Duration(seconds: 15));
    await m.register();
    try {
      return await registered;
    } on TimeoutException {
      // If this device was already registered, onRegistered may not fire
      // again, so fall back to reading the current token.
      // ignore: deprecated_member_use
      return m.getToken();
    }
  }

  static Future<void> disable() async {
    if (!supported) return;
    await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
  }

  /// Handles taps on notifications (deep link) and shows an in app banner
  /// for messages that arrive while the app is open.
  static Future<void> start() async {
    if (!supported || _started) return;
    _started = true;

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _openRoute(initial);
    FirebaseMessaging.onMessageOpenedApp.listen(_openRoute);

    FirebaseMessaging.onMessage.listen((msg) {
      final n = msg.notification;
      messengerKey.currentState?.showSnackBar(SnackBar(
        content: Text(n?.title ?? 'Time for your daily check in'),
        action: SnackBarAction(label: 'Check in', onPressed: () => _openRoute(msg)),
      ));
    });
  }

  /// Notifications carry data {route: '/mood'}; default to the check in.
  static void _openRoute(RemoteMessage msg) {
    final route = msg.data['route'] as String? ?? '/mood';
    const allowed = {'/mood', '/home', '/journal', '/resources'};
    appRouter.push(allowed.contains(route) ? route : '/mood');
  }
}
