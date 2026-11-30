import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/entry_repository.dart';
import '../data/providers.dart';
import '../models/entry.dart';
import '../services/analytics_service.dart';

/// Screen 6: Entry editor (#7).
/// Autosaves a moment after typing stops. Saves go to the device first and
/// sync when online, and the status label shows which one happened.
/// `entryId` is 'new' for a new entry.
class EntryEditorScreen extends ConsumerStatefulWidget {
  const EntryEditorScreen({super.key, required this.entryId});
  final String entryId;

  @override
  ConsumerState<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends ConsumerState<EntryEditorScreen> {
  static const _autosaveDelay = Duration(milliseconds: 1200);

  final _title = TextEditingController();
  final _body = TextEditingController();
  late final String _uid;
  late final EntryRepository _repo;
  late final String _id;
  late final bool _isNew;
  JournalEntry? _entry;
  StreamSubscription? _sub;
  Timer? _debounce;
  SyncState? _status;
  bool _loaded = false;
  bool _deleting = false;
  bool _loggedCreate = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _uid = ref.read(uidProvider).valueOrNull ?? '';
    final repo = _repo = ref.read(entryRepositoryProvider);
    _isNew = widget.entryId == 'new';
    _id = _isNew ? repo.newId(_uid) : widget.entryId;

    if (_isNew) {
      _entry = JournalEntry(id: _id, moodScore: ref.read(todayMoodProvider).valueOrNull?.score);
      _loaded = true;
    }
    _sub = repo.watchOne(_uid, _id).listen((event) {
      final (entry, sync) = event;
      if (!mounted) return;
      setState(() {
        if (!_loaded && entry != null) {
          _entry = entry;
          _title.text = entry.title;
          _body.text = entry.body;
          _loaded = true;
        }
        if (entry != null && _status != null) _status = sync;
      });
    }, onError: (_) {
      if (mounted) setState(() => _error = 'Could not load this entry.');
    });

    _title.addListener(_scheduleSave);
    _body.addListener(_scheduleSave);
  }

  void _scheduleSave() {
    if (!_loaded || _deleting) return;
    _debounce?.cancel();
    setState(() => _status = SyncState.saving);
    _debounce = Timer(_autosaveDelay, _saveNow);
  }

  void _saveNow() {
    _debounce?.cancel();
    final base = _entry ?? JournalEntry(id: _id);
    final next = base.copyWith(title: _title.text, body: _body.text);
    if (next.isEmpty && _isNew) return; // do not create blank entries
    try {
      _repo.save(_uid, next);
      if (_isNew && !_loggedCreate) {
        _loggedCreate = true;
        Analytics.entryCreated();
      }
      _entry = next;
      _error = null;
    } on ArgumentError {
      if (mounted) {
        setState(() {
          _status = SyncState.error;
          _error = 'Entry is too long to save.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _status = SyncState.error;
          _error = 'Could not save. Your text is still here, try again.';
        });
      }
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete entry?'),
        content: const Text('This entry will be permanently deleted. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _deleting = true;
    _debounce?.cancel();
    try {
      await _repo.delete(_uid, _id);
    } catch (_) {
      // Offline deletes are queued by Firestore and finish when back online.
    }
    if (mounted) context.pop();
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) _saveNow(); // flush unsaved typing
    _debounce?.cancel();
    _sub?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  String get _statusText => switch (_status) {
        null => '',
        SyncState.saving => 'Saving...',
        SyncState.savedOffline => 'Saved on this device, will sync when online',
        SyncState.saved => 'Saved',
        SyncState.error => 'Not saved',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New entry' : 'Entry'),
        actions: [
          if (!_isNew || _status != null)
            IconButton(
              tooltip: 'Delete entry',
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: !_loaded
          ? Center(child: _error != null ? Text(_error!) : const CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Icon(
                      _status == SyncState.savedOffline ? Icons.cloud_off : Icons.cloud_done_outlined,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(_statusText, key: const Key('sync-status'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _title,
                  maxLength: JournalEntry.maxTitle,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                TextField(
                  controller: _body,
                  maxLines: null,
                  minLines: 12,
                  maxLength: JournalEntry.maxBody,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    labelText: 'Write freely',
                    alignLabelWithHint: true,
                  ),
                ),
                if (_error != null)
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ),
    );
  }
}
