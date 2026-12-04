import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// The project is on the free Spark plan, so Cloud Functions and Storage run
/// on the Firebase emulators (#12, #8). Start the app with
///   flutter run --dart-define=USE_EMULATORS=true
/// to send Auth, Firestore, Functions and Storage traffic to the local emulators.
const useEmulators = bool.fromEnvironment('USE_EMULATORS');

/// 10.0.2.2 is how the Android emulator reaches your computer.
String get emulatorHost =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : 'localhost';

Future<void> connectToEmulators() async {
  if (!useEmulators) return;
  final host = emulatorHost;
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
  await FirebaseStorage.instance.useStorageEmulator(host, 9199);
  debugPrint('Using Firebase emulators on $host');
}
