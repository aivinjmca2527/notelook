import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/note.dart';

/// Family provider — returns notes for a given folderId.
///
/// Usage: `ref.watch(notesProvider(folderId))`
final notesProvider =
    AsyncNotifierProvider.family<NotesNotifier, List<Note>, int>(
      NotesNotifier.new,
    );

class NotesNotifier extends FamilyAsyncNotifier<List<Note>, int> {
  Isar get _isar => ref.read(isarProvider);

  int get _folderId => arg;

  @override
  Future<List<Note>> build(int folderId) => _fetchAll();

  Future<List<Note>> _fetchAll() {
    return _isar.notes
        .filter()
        .folderIdEqualTo(_folderId)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  /// Create a new note in this folder. Returns the saved note's ID.
  Future<int> add({
    required String title,
    String body = '',
    List<String> tags = const [],
    NoteStatus status = NoteStatus.draft,
    NoteType type = NoteType.note,
    String filePath = '',
    String fileExtension = '',
    String? searchIndex,
  }) async {
    final now = DateTime.now();
    final wordCount = body
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final sizeKb = (body.length / 1024).ceilToDouble();

    final note = Note()
      ..title = title
      ..body = body
      ..folderId = _folderId
      ..tags = tags
      ..status = status
      ..type = type
      ..createdAt = now
      ..updatedAt = now
      ..wordCount = wordCount
      ..sizeKb = sizeKb
      ..filePath = filePath
      ..fileExtension = fileExtension
      ..searchIndex = searchIndex;

    await _isar.writeTxn(() => _isar.notes.put(note));
    state = AsyncData(await _fetchAll());
    return note.id;
  }

  /// Update an existing note.
  Future<void> updateNote(Note note) async {
    note.updatedAt = DateTime.now();
    note.wordCount = note.body
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    note.sizeKb = (note.body.length / 1024).ceilToDouble();

    await _isar.writeTxn(() => _isar.notes.put(note));
    state = AsyncData(await _fetchAll());
  }

  /// Delete a single note.
  Future<void> delete(int noteId) async {
    await _isar.writeTxn(() => _isar.notes.delete(noteId));
    state = AsyncData(await _fetchAll());
  }
}
