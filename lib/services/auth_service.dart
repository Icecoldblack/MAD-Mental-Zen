import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'analytics_service.dart';

/// Wraps Firebase Auth so screens and tests do not talk to it directly (#2).
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  // Looked up when used, so tests can build screens without starting Firebase.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authChanges => _auth.authStateChanges();

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    await Analytics.login('email');
  }

  Future<void> signUp(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await Analytics.signUp();
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      // On web, Firebase opens the Google popup itself; no client ID needed.
      await _auth.signInWithPopup(GoogleAuthProvider());
      await Analytics.login('google');
      return;
    }
    final account = await GoogleSignIn().signIn();
    if (account == null) return; // user cancelled
    final tokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: tokens.accessToken,
      idToken: tokens.idToken,
    );
    await _auth.signInWithCredential(credential);
    await Analytics.login('google');
  }

  Future<void> signOut() async {
    if (!kIsWeb) await GoogleSignIn().signOut();
    await _auth.signOut();
  }

  /// Deletes every journal entry, mood, setting and photo, then the account,
  /// through the deleteUserData Cloud Function (#12).
  Future<void> deleteAllMyData() async {
    await FirebaseFunctions.instance.httpsCallable('deleteUserData').call<void>();
    await signOut();
  }

  /// Turns Firebase error codes into short messages for the UI.
  static String messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'That email address is not valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Wrong email or password.';
        case 'email-already-in-use':
          return 'An account already exists for that email.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          return 'Google sign in was cancelled.';
        case 'popup-blocked':
          return 'Your browser blocked the Google popup. Allow popups and try again.';
        case 'network-request-failed':
          return 'No connection. Check your internet and try again.';
      }
    }
    // In debug builds, show the real error so setup problems are easy to spot.
    if (kDebugMode) return 'Something went wrong: $error';
    return 'Something went wrong. Please try again.';
  }
}
