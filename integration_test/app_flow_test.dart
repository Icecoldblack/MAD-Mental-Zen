// End to end test of the main flow (#15), run on a device against the local
// Firebase emulators so no real data is touched:
//
//   firebase emulators:start --only auth,firestore,functions,storage --project mental-zen-baa3f
//   flutter test integration_test --dart-define=USE_EMULATORS=true
//
// Flow: sign up -> log a mood -> see it on Home -> write a journal entry ->
// find it with search -> delete it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mental_zen/main.dart' as app;

Future<void> settle(WidgetTester t, [int seconds = 3]) async {
  for (var i = 0; i < seconds * 4; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign up, check in, journal, search and delete', (t) async {
    app.main();
    await settle(t, 6);

    // Sign up with a fresh emulator account.
    final email = 'e2e${DateTime.now().millisecondsSinceEpoch}@test.dev';
    await t.tap(find.text('New here? Create an account'));
    await settle(t, 1);
    await t.enterText(find.widgetWithText(TextFormField, 'Email'), email);
    await t.enterText(find.widgetWithText(TextFormField, 'Password'), 'secret123');
    await t.tap(find.widgetWithText(FilledButton, 'Create account'));
    await settle(t, 6);
    expect(find.text('How are you today?'), findsOneWidget);

    // Log a mood of 4 with the School tag.
    await t.tap(find.text('Log mood'));
    await settle(t, 2);
    await t.tap(find.byKey(const Key('mood-4')));
    await t.tap(find.text('School'));
    await t.tap(find.text('Save check in'));
    await settle(t, 4);
    expect(find.textContaining('Today: 4 of 5'), findsOneWidget);

    // Write a journal entry.
    await t.tap(find.text('New entry'));
    await settle(t, 2);
    await t.enterText(find.widgetWithText(TextField, 'Title'), 'E2E lab day');
    await t.enterText(find.widgetWithText(TextField, 'Write freely'), 'Finished the lab early.');
    await settle(t, 3); // autosave
    await t.pageBack();
    await settle(t, 2);

    // Find it in the Journal with search.
    await t.tap(find.text('Journal'));
    await settle(t, 2);
    await t.enterText(find.byType(TextField).first, 'lab day');
    await settle(t, 1);
    expect(find.text('E2E lab day'), findsOneWidget);

    // Delete it.
    await t.tap(find.text('E2E lab day'));
    await settle(t, 2);
    await t.tap(find.byTooltip('Delete entry'));
    await settle(t, 1);
    await t.tap(find.text('Delete'));
    await settle(t, 3);
    expect(find.text('E2E lab day'), findsNothing);
  });
}
