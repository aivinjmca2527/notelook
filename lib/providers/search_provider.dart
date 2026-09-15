import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../models/note.dart';
import '../models/folder.dart';
import '../core/database.dart';

// 1. Tracks what the user is currently typing
final searchProvider = StateProvider<String>((ref) => '');

// 2. Debouncer: waits 300 ms after typing stops — no rxdart needed
// ponytail: Timer replaces rxdart dep entirely, one less package
final debouncedSearchProvider = StateProvider<String>((ref) {
  Timer? timer;
  ref.listen<String>(searchProvider, (_, next) {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 300), () {
      ref.controller.state = next;
    });
  });
  ref.onDispose(() => timer?.cancel());
  return '';
});

// 3. The search engine — uses Isar-generated index methods
final searchResultsProvider = FutureProvider.autoDispose<List<Note>>((
  ref,
) async {
  final query = ref.watch(debouncedSearchProvider).trim();

  if (query.isEmpty) return [];

  final isar = ref.watch(isarProvider);

  // Split the query into words so multi-word queries work naturally.
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  if (words.isEmpty) return [];

  final Set<int> matchedIds = {};
  final List<Note> results = [];

  // --- Pass 1: word-index lookup (fast, covers PDF/PPTX/txt/md content) ---
  for (final word in words) {
    final hits = await isar.notes
        .where()
        .searchWordsElementStartsWith(word)
        .findAll();
    for (final note in hits) {
      if (matchedIds.add(note.id)) results.add(note);
    }
  }

  // --- Pass 2: title + body filter (uses Isar filter, NOT Dart findAll) ---
  // ponytail: filter().titleContains() runs in Isar engine, not Dart heap
  final lowerQuery = query.toLowerCase();
  final titleHits = await isar.notes
      .filter()
      .titleContains(lowerQuery, caseSensitive: false)
      .findAll();
  for (final note in titleHits) {
    if (matchedIds.add(note.id)) results.add(note);
  }

  final bodyHits = await isar.notes
      .filter()
      .bodyContains(lowerQuery, caseSensitive: false)
      .limit(50) // ponytail: cap body scan results, body can be huge
      .findAll();
  for (final note in bodyHits) {
    if (matchedIds.add(note.id)) results.add(note);
  }

  // Sort: most recently updated first
  results.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return results;
});

// 4. Folder search engine
final folderSearchResultsProvider = FutureProvider.autoDispose<List<Folder>>((ref) async {
  final query = ref.watch(debouncedSearchProvider).trim().toLowerCase();
  if (query.isEmpty) return [];

  final isar = ref.watch(isarProvider);
  return await isar.folders
      .filter()
      .nameContains(query, caseSensitive: false)
      .sortByCreatedAtDesc()
      .findAll();
});
