import 'package:cloud_firestore/cloud_firestore.dart';

/// A private journal entry at users/{uid}/entries/{id} (#6, #7).
class JournalEntry {
  JournalEntry({
    required this.id,
    this.title = '',
    this.body = '',
    this.moodScore,
    this.imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String title;
  final String body;
  final int? moodScore;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const maxTitle = 120;
  static const maxBody = 20000;

  bool get isEmpty => title.trim().isEmpty && body.trim().isEmpty;

  /// Title to show in lists: the title, else the first line of the body.
  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    final first = body.trim().split('\n').first;
    if (first.isEmpty) return 'Untitled';
    return first.length > 40 ? '${first.substring(0, 40)}...' : first;
  }

  /// Case insensitive keyword match on title and body.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) || body.toLowerCase().contains(q);
  }

  JournalEntry copyWith({
    String? title,
    String? body,
    int? moodScore,
    String? imageUrl,
    bool clearImage = false,
  }) =>
      JournalEntry(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        moodScore: moodScore ?? this.moodScore,
        imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'moodScore': moodScore,
        'imageUrl': imageUrl,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory JournalEntry.fromMap(String id, Map<String, dynamic> m) => JournalEntry(
        id: id,
        title: (m['title'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        moodScore: m['moodScore'] as int?,
        imageUrl: m['imageUrl'] as String?,
        createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
        updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
      );
}
