import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database.dart';
import '../../core/theme.dart';
import '../../models/folder.dart';
import '../../models/note.dart';

/// ponytail: Fetches all folders and their notes in one go for the share tree.
final _shareDataProvider = FutureProvider.autoDispose<Map<Folder, List<Note>>>((ref) async {
  final isar = ref.read(isarProvider);
  
  final allFolders = await isar.folders.where().findAll();
  final allNotes = await isar.notes.where().findAll();
  
  final map = <Folder, List<Note>>{};
  for (final folder in allFolders) {
    map[folder] = allNotes.where((n) => n.folderId == folder.id).toList();
  }
  return map;
});

class ShareScreen extends ConsumerStatefulWidget {
  const ShareScreen({super.key});

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  String _searchQuery = '';
  final Set<int> _selectedNoteIds = {};
  
  bool _isFolderSelected(List<Note> notesInFolder) {
    if (notesInFolder.isEmpty) return false;
    return notesInFolder.every((n) => _selectedNoteIds.contains(n.id));
  }

  void _toggleFolder(List<Note> notesInFolder, bool select) {
    setState(() {
      for (final note in notesInFolder) {
        if (select) {
          _selectedNoteIds.add(note.id);
        } else {
          _selectedNoteIds.remove(note.id);
        }
      }
    });
  }

  void _toggleNote(int noteId) {
    setState(() {
      if (_selectedNoteIds.contains(noteId)) {
        _selectedNoteIds.remove(noteId);
      } else {
        _selectedNoteIds.add(noteId);
      }
    });
  }

  Future<void> _shareSelected(List<Note> allNotes) async {
    if (_selectedNoteIds.isEmpty) return;
    
    final selectedNotes = allNotes.where((n) => _selectedNoteIds.contains(n.id)).toList();
    final xFiles = <XFile>[];
    final tempDir = await getTemporaryDirectory();
    
    for (final note in selectedNotes) {
      if (note.type == NoteType.file && note.filePath.isNotEmpty && File(note.filePath).existsSync()) {
        xFiles.add(XFile(note.filePath));
      } else {
        // ponytail: export text notes as .txt on the fly
        final tempFile = File('${tempDir.path}/${note.title}.txt');
        await tempFile.writeAsString(note.body);
        xFiles.add(XFile(tempFile.path));
      }
    }
    
    if (xFiles.isNotEmpty) {
      await SharePlus.instance.share(
        ShareParams(files: xFiles),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(_shareDataProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Share Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          dataAsync.maybeWhen(
            data: (map) {
              final allNotes = map.values.expand((n) => n).toList();
              return IconButton(
                icon: const Icon(Icons.send_rounded),
                tooltip: 'Preview & Share',
                onPressed: _selectedNoteIds.isEmpty ? null : () => _shareSelected(allNotes),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search notes to share...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
            ),
          ),
          
          // List
          Expanded(
            child: dataAsync.when(
              data: (map) {
                // Filter by search query
                final filteredMap = <Folder, List<Note>>{};
                for (final entry in map.entries) {
                  final folder = entry.key;
                  final notes = entry.value;
                  
                  final matchedNotes = notes.where((n) => 
                    n.title.toLowerCase().contains(_searchQuery) ||
                    folder.name.toLowerCase().contains(_searchQuery)
                  ).toList();
                  
                  if (matchedNotes.isNotEmpty || folder.name.toLowerCase().contains(_searchQuery)) {
                    filteredMap[folder] = matchedNotes.isEmpty ? notes : matchedNotes;
                  }
                }

                if (filteredMap.isEmpty) {
                  return const Center(child: Text('No results', style: TextStyle(color: AppColors.textSecondary)));
                }

                return ListView.builder(
                  itemCount: filteredMap.length,
                  itemBuilder: (context, index) {
                    final folder = filteredMap.keys.elementAt(index);
                    final notes = filteredMap[folder]!;
                    if (notes.isEmpty) return const SizedBox.shrink();

                    final isFolderChecked = _isFolderSelected(notes);
                    
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Folder Header
                        Container(
                          color: isFolderChecked ? AppColors.primary.withValues(alpha: 0.1) : null,
                          child: Material(
                            type: MaterialType.transparency,
                            child: CheckboxListTile(
                              value: isFolderChecked,
                              onChanged: (val) => _toggleFolder(notes, val ?? false),
                              title: Row(
                                children: [
                                  const Icon(Icons.folder, color: AppColors.textSecondary, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(folder.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                                ],
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor: AppColors.primary,
                            ),
                          ),
                        ),
                        // Notes in Folder
                        ...notes.map((note) {
                          final isChecked = _selectedNoteIds.contains(note.id);
                          return Container(
                            margin: const EdgeInsets.only(left: 32, right: 16, top: 4, bottom: 4),
                            decoration: BoxDecoration(
                              color: isChecked ? const Color(0xFFE8F5E9) : AppColors.surface,
                              border: Border.all(
                                color: isChecked ? const Color(0xFF4CAF50) : Colors.transparent,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Material(
                              type: MaterialType.transparency,
                              child: CheckboxListTile(
                                value: isChecked,
                                onChanged: (_) => _toggleNote(note.id),
                                title: Text(note.title, style: const TextStyle(fontSize: 14)),
                                controlAffinity: ListTileControlAffinity.leading,
                                activeColor: const Color(0xFF4CAF50),
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                            ),
                          );
                        }),
                        const Divider(),
                      ],
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
