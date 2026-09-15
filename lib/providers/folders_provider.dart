import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/folder.dart';
import '../models/note.dart';

/// Full CRUD provider for folders.
///
/// Uses AsyncNotifierProvider so UI gets loading / data / error states
/// automatically via AsyncValue.
final foldersProvider = AsyncNotifierProvider<FoldersNotifier, List<Folder>>(
  FoldersNotifier.new,
);

class FoldersNotifier extends AsyncNotifier<List<Folder>> {
  Isar get _isar => ref.read(isarProvider);

  @override
  Future<List<Folder>> build() => _fetchAll();

  Future<List<Folder>> _fetchAll() {
    return _isar.folders.where().sortByCreatedAtDesc().findAll();
  }

  /// Create a new folder and refresh.
  /// [parentId] = 0 means root-level.
  Future<void> add(String name, {int parentId = 0}) async {
    final folder = Folder()
      ..name = name
      ..createdAt = DateTime.now()
      ..parentId = parentId
      ..itemCount = 0;

    await _isar.writeTxn(() => _isar.folders.put(folder));
    state = AsyncData(await _fetchAll());
  }

  /// Rename an existing folder.
  Future<void> rename(int id, String newName) async {
    final folder = await _isar.folders.get(id);
    if (folder == null) return;

    folder.name = newName;
    await _isar.writeTxn(() => _isar.folders.put(folder));
    state = AsyncData(await _fetchAll());
  }

  /// Delete a folder and all notes inside it, plus all nested subfolders.
  Future<void> delete(int id) async {
    await _isar.writeTxn(() async {
      await _deleteRecursive(id);
    });
    state = AsyncData(await _fetchAll());
  }

  /// Recursively delete a folder and its children (inside a write txn).
  Future<void> _deleteRecursive(int folderId) async {
    // Find child folders
    final childFolders = await _isar.folders
        .filter()
        .parentIdEqualTo(folderId)
        .findAll();

    // Recursively delete each child
    for (final child in childFolders) {
      await _deleteRecursive(child.id);
    }

    // Remove notes in this folder
    await _isar.notes.filter().folderIdEqualTo(folderId).deleteAll();

    // Remove the folder itself
    await _isar.folders.delete(folderId);
  }

  /// Increment or decrement the cached item count.
  Future<void> updateItemCount(int folderId, int delta) async {
    final folder = await _isar.folders.get(folderId);
    if (folder == null) return;

    folder.itemCount = (folder.itemCount + delta).clamp(0, 999999);
    await _isar.writeTxn(() => _isar.folders.put(folder));
    state = AsyncData(await _fetchAll());
  }
}

/// Provider that returns only root-level folders (parentId == 0).
/// ponytail: single Isar query, watches foldersProvider for invalidation only
final rootFoldersProvider = FutureProvider<List<Folder>>((ref) async {
  ref.watch(foldersProvider);
  final isar = ref.read(isarProvider);
  return isar.folders
      .filter()
      .parentIdEqualTo(0)
      .sortByCreatedAtDesc()
      .findAll();
});

/// Provider that returns subfolders of a given parent folder.
final subFoldersProvider = FutureProvider.family<List<Folder>, int>((
  ref,
  parentId,
) async {
  ref.watch(foldersProvider);
  final isar = ref.read(isarProvider);
  return isar.folders
      .filter()
      .parentIdEqualTo(parentId)
      .sortByCreatedAtDesc()
      .findAll();
});

/// Builds the breadcrumb path from a folder up to root.
/// Returns list from root → current folder.
final folderBreadcrumbProvider = FutureProvider.family<List<Folder>, int>((
  ref,
  folderId,
) async {
  final isar = ref.read(isarProvider);
  final crumbs = <Folder>[];

  int? currentId = folderId;
  while (currentId != null && currentId != 0) {
    final folder = await isar.folders.get(currentId);
    if (folder == null) break;
    crumbs.insert(0, folder);
    currentId = folder.parentId == 0 ? null : folder.parentId;
  }

  return crumbs;
});

/// Returns the 10 most recently created folders across the entire archive.
final recentFoldersProvider = FutureProvider<List<Folder>>((ref) async {
  ref.watch(foldersProvider);
  final isar = ref.read(isarProvider);
  return isar.folders.where().sortByCreatedAtDesc().limit(10).findAll();
});
