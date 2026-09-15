import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database.dart';
import '../models/note.dart';

/// Fetches a single Note by id. Returns null if not found.
final noteByIdProvider =
    FutureProvider.family<Note?, int>((ref, id) async {
  final isar = ref.read(isarProvider);
  return isar.notes.get(id);
});
