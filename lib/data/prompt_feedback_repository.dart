import 'package:cloud_firestore/cloud_firestore.dart';

import '../ai/prompt_engine.dart';
import '../models/mood.dart';

/// Stores whether today's prompt was helpful at users/{uid}/prompts/{yyyy-MM-dd}
/// (#13). Used for the in app helpful rate. Stores the category and reason,
/// never journal text.
abstract class PromptFeedbackRepository {
  Stream<bool?> watchToday(String uid);
  Future<void> rate(String uid, PromptSuggestion s, bool helpful);
}

class FirestorePromptFeedbackRepository implements PromptFeedbackRepository {
  FirestorePromptFeedbackRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _today(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('prompts')
      .doc(Mood.dateKey(DateTime.now()));

  @override
  Stream<bool?> watchToday(String uid) =>
      _today(uid).snapshots().map((s) => s.data()?['helpful'] as bool?);

  @override
  Future<void> rate(String uid, PromptSuggestion s, bool helpful) => _today(uid).set({
        'kind': s.kind.name,
        'category': s.category.name,
        'prompt': s.prompt,
        'reason': s.reason,
        'helpful': helpful,
        'ratedAt': FieldValue.serverTimestamp(),
      });
}
