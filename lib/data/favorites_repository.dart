import 'package:cloud_firestore/cloud_firestore.dart';

/// Saved resources at users/{uid}/favorites/{resourceId} (#9).
abstract class FavoritesRepository {
  Stream<Set<String>> watch(String uid);
  Future<void> setSaved(String uid, String resourceId, bool saved);
}

class FirestoreFavoritesRepository implements FavoritesRepository {
  FirestoreFavoritesRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _favs(String uid) =>
      _db.collection('users').doc(uid).collection('favorites');

  @override
  Stream<Set<String>> watch(String uid) =>
      _favs(uid).snapshots().map((q) => q.docs.map((d) => d.id).toSet());

  @override
  Future<void> setSaved(String uid, String resourceId, bool saved) => saved
      ? _favs(uid).doc(resourceId).set({'savedAt': FieldValue.serverTimestamp()})
      : _favs(uid).doc(resourceId).delete();
}
