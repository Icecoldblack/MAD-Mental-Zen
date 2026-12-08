import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/screens/sign_in_screen.dart';
import 'package:mental_zen/services/auth_service.dart';

void main() {
  group('AuthService.messageFor', () {
    String msg(String code) => AuthService.messageFor(FirebaseAuthException(code: code));

    test('wrong email or password all give one safe message', () {
      // Same message for each, so the app does not reveal which accounts exist.
      for (final code in ['user-not-found', 'wrong-password', 'invalid-credential']) {
        expect(msg(code), 'Wrong email or password.');
      }
    });

    test('specific sign up and network errors', () {
      expect(msg('invalid-email'), 'That email address is not valid.');
      expect(msg('email-already-in-use'), 'An account already exists for that email.');
      expect(msg('weak-password'), 'Password must be at least 6 characters.');
      expect(msg('network-request-failed'), contains('No connection'));
    });

    test('unknown errors get a generic message', () {
      // Tests run in debug mode, so the real error is included.
      expect(msg('something-new'), startsWith('Something went wrong'));
      expect(AuthService.messageFor(Exception('boom')), contains('boom'));
    });
  });

  group('SignInScreen validation', () {
    Future<void> pump(WidgetTester tester) async {
      // Phone sized screen so the whole sign in layout fits.
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: SignInScreen()));
    }

    testWidgets('shows the Mental Zen name and tagline', (tester) async {
      await pump(tester);
      expect(find.text('Mental Zen'), findsOneWidget);
      expect(find.text('Your private space to check in and reflect'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('empty form shows both field errors and does not submit', (tester) async {
      await pump(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(find.text('At least 6 characters'), findsOneWidget);
    });

    testWidgets('short password is rejected before calling Firebase', (tester) async {
      await pump(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'me@student.gsu.edu');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), '123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(find.text('Enter a valid email'), findsNothing);
      expect(find.text('At least 6 characters'), findsOneWidget);
    });

    testWidgets('forgot password asks for an email first', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Forgot password?'));
      await tester.pump();
      expect(find.textContaining('Enter your email first'), findsOneWidget);
    });

    testWidgets('can switch to create account and back', (tester) async {
      await pump(tester);
      await tester.tap(find.text('New here? Create an account'));
      await tester.pump();
      expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Forgot password?'), findsNothing);
      await tester.tap(find.text('Have an account? Sign in'));
      await tester.pump();
      expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    });
  });
}
