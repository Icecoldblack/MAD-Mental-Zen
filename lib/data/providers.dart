import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/entry.dart';
import '../models/mood.dart';
import '../models/reminder.dart';
import '../services/remote_config_service.dart';
import '../ai/prompt_engine.dart';
import 'entry_repository.dart';
import 'favorites_repository.dart';
import 'photo_repository.dart';
import 'prompt_feedback_repository.dart';
import 'reminder_repository.dart';
import 'mood_repository.dart';

/// Current signed in user id, or null.
final uidProvider = StreamProvider<String?>(
  (ref) => FirebaseAuth.instance.authStateChanges().map((u) => u?.uid),
);

final moodRepositoryProvider = Provider<MoodRepository>((ref) => FirestoreMoodRepository());

/// Today's mood for the signed in user (null when not logged yet).
final todayMoodProvider = StreamProvider<Mood?>((ref) {
  final uid = ref.watch(uidProvider).valueOrNull;
  if (uid == null) return Stream.value(null);
  return ref.watch(moodRepositoryProvider).watchDay(uid, DateTime.now());
});

/// Last 30 days of moods, newest first.
final recentMoodsProvider = StreamProvider<List<Mood>>((ref) {
  final uid = ref.watch(uidProvider).valueOrNull;
  if (uid == null) return Stream.value(const []);
  return ref.watch(moodRepositoryProvider).watchRecent(uid);
});

/// Days in a row with a check in, counting back from today
/// (or from yesterday if today is not logged yet).
int currentStreak(List<Mood> moods, DateTime today) {
  final logged = moods.map((m) => m.id).toSet();
  var day = DateTime(today.year, today.month, today.day);
  if (!logged.contains(Mood.dateKey(day))) {
    day = day.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (logged.contains(Mood.dateKey(day))) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

final entryRepositoryProvider = Provider<EntryRepository>((ref) => FirestoreEntryRepository());

/// All journal entries, newest first (#6).
final entriesProvider = StreamProvider<List<JournalEntry>>((ref) {
  final uid = ref.watch(uidProvider).valueOrNull;
  if (uid == null) return Stream.value(const []);
  return ref.watch(entryRepositoryProvider).watchAll(uid);
});

final favoritesRepositoryProvider =
    Provider<FavoritesRepository>((ref) => FirestoreFavoritesRepository());

/// Ids of resources the user saved (#9).
final favoritesProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(uidProvider).valueOrNull;
  if (uid == null) return Stream.value(const {});
  return ref.watch(favoritesRepositoryProvider).watch(uid);
});

final promptFeedbackRepositoryProvider =
    Provider<PromptFeedbackRepository>((ref) => FirestorePromptFeedbackRepository());

/// Today's reflective prompt from the last 14 days of moods (#13).
final promptSuggestionProvider = Provider<PromptSuggestion?>((ref) {
  final moods = ref.watch(recentMoodsProvider);
  return moods.whenOrNull(data: (list) => PromptEngine.suggest(list, DateTime.now()));
});

/// Whether today's prompt was rated helpful (null = not rated yet).
final promptRatingProvider = StreamProvider<bool?>((ref) {
  final uid = ref.watch(uidProvider).valueOrNull;
  if (uid == null) return Stream.value(null);
  return ref.watch(promptFeedbackRepositoryProvider).watchToday(uid);
});

/// Feature flag for the AI prompt card, controlled by Remote Config (#16).
final remotePromptCardEnabledProvider = Provider<bool>(
  (ref) => ref.watch(appFlagsProvider).valueOrNull?.showAiPromptCard ?? true,
);

final reminderRepositoryProvider =
    Provider<ReminderRepository>((ref) => FirestoreReminderRepository());

/// Reminder settings for the signed in user (#11).
final reminderSettingsProvider = StreamProvider<ReminderSettings>((ref) {
  final uid = ref.watch(uidProvider).valueOrNull;
  if (uid == null) return Stream.value(const ReminderSettings());
  return ref.watch(reminderRepositoryProvider).watch(uid);
});

final photoRepositoryProvider = Provider<PhotoRepository>((ref) => PhotoRepository());
