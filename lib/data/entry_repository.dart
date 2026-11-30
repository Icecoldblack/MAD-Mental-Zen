import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/entry.dart';

/// Where a save stands, shown in the editor (#7).
enum SyncState { saving, savedOffline, saved, error }

abstract class EntryRepository {
  /// A new id made on the device, so a new entry can be saved while offline.
  String newId(String uid);
  Stream<List<JournalEntry>> watchAll(String uid);

  /// The entry plus whether its latest change has reached the server.
  Stream<(JournalEntry?, SyncState)> watchOne(String uid, String id);

  /// Writes locally right away; Firestore syncs it when online. Does not wait
  /// for the server, so it never hangs offline.
  void save(String uid, JournalEntry entry);
  Future<void> delete(String uid, String id);
}

class FirestoreEntryRepository implements EntryRepository {
  FirestoreEntryRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _entries(String uid) =>
      _db.collection('users').doc(uid).collection('entries');

  @override
  String newId(String uid) => _entries(uid).doc().id;

  @override
  Stream<List<JournalEntry>> watchAll(String uid) => _entries(uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((q) => q.docs.map((d) => JournalEntry.fromMap(d.id, d.data())).toList());

  @override
  Stream<(JournalEntry?, SyncState)> watchOne(String uid, String id) => _entries(uid)
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .map((s) => (
            s.exists ? JournalEntry.fromMap(s.id, s.data()!) : null,
            s.metadata.hasPendingWrites ? SyncState.savedOffline : SyncState.saved,
          ));

  @override
  void save(String uid, JournalEntry entry) {
    if (entry.title.length > JournalEntry.maxTitle || entry.body.length > JournalEntry.maxBody) {
      throw ArgumentError('Entry is too long');
    }
    // Not awaited on purpose: the future only completes when the server
    // confirms, which never happens offline. watchOne reports sync status.
    _entries(uid).doc(entry.id).set(entry.toMap());
  }

  @override
  Future<void> delete(String uid, String id) => _entries(uid).doc(id).delete();
}
