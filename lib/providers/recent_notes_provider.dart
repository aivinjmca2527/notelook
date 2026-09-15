import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/note.dart';

/// Returns the 10 most recently updated notes across all folders.
final recentNotesProvider =
    AsyncNotifierProvider<RecentNotesNotifier, List<Note>>(
  RecentNotesNotifier.new,
);

class RecentNotesNotifier extends AsyncNotifier<List<Note>> {
  Isar get _isar => ref.read(isarProvider);

  @override
  Future<List<Note>> build() => _fetchRecent();

  Future<List<Note>> _fetchRecent() {
    return _isar.notes.where().sortByUpdatedAtDesc().limit(10).findAll();
  }

  Future<void> refresh() async {
    state = AsyncData(await _fetchRecent());
  }
}
