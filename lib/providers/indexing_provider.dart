import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database.dart';
import '../models/note.dart';
import '../utils/file_extractor.dart';

/// Status of a single indexing job.
enum IndexJobStatus { running, done, failed }

class IndexJob {
  final int noteId;
  final String noteTitle;
  final IndexJobStatus status;
  final String? error;

  const IndexJob({
    required this.noteId,
    required this.noteTitle,
    required this.status,
    this.error,
  });

  IndexJob copyWith({IndexJobStatus? status, String? error}) => IndexJob(
    noteId: noteId,
    noteTitle: noteTitle,
    status: status ?? this.status,
    error: error ?? this.error,
  );
}

/// Global list of indexing jobs. Newest first.
final indexingProvider =
    NotifierProvider<IndexingNotifier, List<IndexJob>>(IndexingNotifier.new);

/// True if any job is currently running.
final hasActiveIndexingProvider = Provider<bool>((ref) {
  return ref.watch(indexingProvider).any((j) => j.status == IndexJobStatus.running);
});

class IndexingNotifier extends Notifier<List<IndexJob>> {
  @override
  List<IndexJob> build() => [];

  /// Queue a note for background text extraction & index write.
  /// Call this right after saving the note to Isar.
  void enqueue({
    required int noteId,
    required String noteTitle,
    required String filePath,
    required String fileExtension,
  }) {
    final job = IndexJob(
      noteId: noteId,
      noteTitle: noteTitle,
      status: IndexJobStatus.running,
    );
    state = [job, ...state];

    // Fire and forget — runs on isolate via file_extractor
    _runIndexing(noteId, filePath, fileExtension);
  }

  Future<void> _runIndexing(
    int noteId,
    String filePath,
    String fileExtension,
  ) async {
    try {
      final text = await extractTextFromFile(filePath, fileExtension);
      final isar = ref.read(isarProvider);
      final note = await isar.notes.get(noteId);
      if (note != null) {
        note.searchIndex = text;
        await isar.writeTxn(() => isar.notes.put(note));
      }
      _updateJob(noteId, IndexJobStatus.done);
    } catch (e) {
      _updateJob(noteId, IndexJobStatus.failed, error: e.toString());
    }
  }

  void _updateJob(int noteId, IndexJobStatus status, {String? error}) {
    state = [
      for (final j in state)
        if (j.noteId == noteId) j.copyWith(status: status, error: error) else j,
    ];
  }

  /// Clear completed/failed jobs from the list.
  void clearFinished() {
    state = state.where((j) => j.status == IndexJobStatus.running).toList();
  }
}
