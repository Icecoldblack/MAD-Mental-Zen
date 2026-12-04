import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../data/entry_repository.dart';
import '../data/providers.dart';
import '../models/entry.dart';
import '../services/analytics_service.dart';
import '../services/emulators.dart';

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
  double? _uploadProgress; // null = not uploading
  StreamSubscription? _uploadSub;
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

  /// Picks a photo, uploads it with a progress bar, then saves its URL on the
  /// entry (#8). Photos are resized and compressed to stay well under 5 MB.
  Future<void> _attachPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 75,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _uploadProgress = 0;
      _error = null;
    });
    _uploadSub?.cancel();
    _uploadSub = ref.read(photoRepositoryProvider).upload(_uid, _id, bytes).listen(
      (p) {
        if (!mounted) return;
        setState(() => _uploadProgress = p.fraction);
        if (p.done) {
          final base = (_entry ?? JournalEntry(id: _id))
              .copyWith(title: _title.text, body: _body.text, imageUrl: p.url);
          _repo.save(_uid, base);
          setState(() {
            _entry = base;
            _uploadProgress = null;
          });
        }
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _uploadProgress = null;
          _error = e is ArgumentError
              ? 'That photo is too large. Pick one under 5 MB.'
              : useEmulators
                  ? 'Photo upload failed. Check your connection and try again.'
                  : 'Photos use the Storage emulator on the free plan. Start the app with the emulators (see README).';
        });
      },
    );
  }

  Future<void> _removePhoto() async {
    final e = _entry;
    if (e == null) return;
    try {
      await ref.read(photoRepositoryProvider).delete(_uid, _id);
    } catch (_) {
      // Keep going: removing the link from the entry still hides the photo.
    }
    final next = e.copyWith(title: _title.text, body: _body.text, clearImage: true);
    _repo.save(_uid, next);
    if (mounted) setState(() => _entry = next);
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
      if (_entry?.imageUrl != null) {
        await ref.read(photoRepositoryProvider).delete(_uid, _id);
      }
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
    _uploadSub?.cancel();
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
                _PhotoSection(
                  imageUrl: _entry?.imageUrl,
                  progress: _uploadProgress,
                  onAttach: _attachPhoto,
                  onRemove: _removePhoto,
                ),
                if (_error != null)
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ),
    );
  }
}

/// Photo preview, upload progress and attach or remove buttons (#8).
class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.imageUrl,
    required this.progress,
    required this.onAttach,
    required this.onRemove,
  });

  final String? imageUrl;
  final double? progress;
  final VoidCallback onAttach;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (progress != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Uploading photo ${(progress! * 100).round()}%'),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: progress, minHeight: 8),
          ],
        ),
      );
    }
    if (imageUrl == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: onAttach,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Attach photo'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              imageUrl!,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (c, child, p) => p == null
                  ? child
                  : const SizedBox(height: 220, child: Center(child: CircularProgressIndicator())),
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 120,
                child: Center(child: Text('Photo could not load. Is the Storage emulator running?')),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remove photo'),
          ),
        ],
      ),
    );
  }
}
