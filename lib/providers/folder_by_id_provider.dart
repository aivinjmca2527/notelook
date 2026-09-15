import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notelook/providers/folders_provider.dart';

import '../core/database.dart';
import '../models/folder.dart';

/// Fetches single Folder by id. Returns null if not found.
final folderByIdProvider = FutureProvider.family<Folder?, int>((ref, id) async {
  ref.watch(foldersProvider);
  final isar = ref.read(isarProvider);
  return isar.folders.get(id);
});
