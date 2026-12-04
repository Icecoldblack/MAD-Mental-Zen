import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Upload state for the progress bar (#8).
class UploadProgress {
  const UploadProgress(this.fraction, {this.url});

  /// 0.0 to 1.0.
  final double fraction;

  /// Download URL, set once the upload finishes.
  final String? url;

  bool get done => url != null;
}

/// Journal photos in Cloud Storage at users/{uid}/entries/{entryId}.jpg (#8).
/// Storage rules allow only the owner, images only, under 5 MB.
/// Runs on the Storage emulator because the project is on the free plan.
class PhotoRepository {
  PhotoRepository([FirebaseStorage? storage]) : _storage = storage ?? FirebaseStorage.instance;
  final FirebaseStorage _storage;

  static const maxBytes = 5 * 1024 * 1024;

  Reference _ref(String uid, String entryId) => _storage.ref('users/$uid/entries/$entryId.jpg');

  /// Uploads [bytes] and reports progress; the last event carries the URL.
  Stream<UploadProgress> upload(String uid, String entryId, Uint8List bytes) async* {
    if (bytes.length >= maxBytes) {
      throw ArgumentError('Photo must be under 5 MB');
    }
    final task = _ref(uid, entryId).putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    await for (final snap in task.snapshotEvents) {
      final total = snap.totalBytes == 0 ? 1 : snap.totalBytes;
      if (snap.state == TaskState.success) {
        yield UploadProgress(1, url: await snap.ref.getDownloadURL());
        return;
      }
      if (snap.state == TaskState.error || snap.state == TaskState.canceled) {
        throw StateError('Upload failed');
      }
      yield UploadProgress(snap.bytesTransferred / total);
    }
  }

  Future<void> delete(String uid, String entryId) async {
    try {
      await _ref(uid, entryId).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
