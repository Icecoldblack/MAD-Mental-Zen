import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reminder.dart';

/// Reminder settings and this device's push token at users/{uid}/reminders/daily (#11).
abstract class ReminderRepository {
  Stream<ReminderSettings> watch(String uid);
  Future<void> save(String uid, ReminderSettings s);
  Future<void> addToken(String uid, String token);
}

class FirestoreReminderRepository implements ReminderRepository {
  FirestoreReminderRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid).collection('reminders').doc('daily');

  @override
  Stream<ReminderSettings> watch(String uid) =>
      _doc(uid).snapshots().map((s) => ReminderSettings.fromMap(s.data()));

  @override
  Future<void> save(String uid, ReminderSettings s) => _doc(uid).set({
        ...s.toMap(),
        'timezoneOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> addToken(String uid, String token) => _doc(uid).set({
        'tokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true));
}
