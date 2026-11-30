import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/mood.dart';

/// Reads and writes moods at users/{uid}/moods/{yyyy-MM-dd} (#5).
/// An interface so widget tests can swap in a fake.
abstract class MoodRepository {
  /// Today's mood, or null if not logged yet. Emits again on every change.
  Stream<Mood?> watchDay(String uid, DateTime day);

  /// Most recent moods first, for streaks and trends.
  Stream<List<Mood>> watchRecent(String uid, {int days = 30});

  /// Creates or updates the mood for its day. Throws ArgumentError on a bad score.
  Future<void> save(String uid, Mood mood);
}

class FirestoreMoodRepository implements MoodRepository {
  FirestoreMoodRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _moods(String uid) =>
      _db.collection('users').doc(uid).collection('moods');

  @override
  Stream<Mood?> watchDay(String uid, DateTime day) {
    final id = Mood.dateKey(day);
    return _moods(uid).doc(id).snapshots().map(
          (s) => s.exists ? Mood.fromMap(s.id, s.data()!) : null,
        );
  }

  @override
  Stream<List<Mood>> watchRecent(String uid, {int days = 30}) {
    // Filter on the stored 'date' field (yyyy-MM-dd sorts like a date) and
    // sort on the device. A single field range needs no composite index.
    final since = Mood.dateKey(DateTime.now().subtract(Duration(days: days - 1)));
    return _moods(uid)
        .where('date', isGreaterThanOrEqualTo: since)
        .snapshots()
        .map((q) => q.docs.map((d) => Mood.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => b.id.compareTo(a.id)));
  }

  @override
  Future<void> save(String uid, Mood mood) async {
    if (!Mood.isValidScore(mood.score)) {
      throw ArgumentError('Mood score must be 1 to 5');
    }
    final ref = _moods(uid).doc(mood.id);
    await _db.runTransaction((tx) async {
      final existing = await tx.get(ref);
      tx.set(ref, {
        ...mood.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }
}
