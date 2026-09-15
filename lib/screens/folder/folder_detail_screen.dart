import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/folder.dart';
import '../../models/note.dart';
import '../../providers/folder_by_id_provider.dart';
import '../../providers/folders_provider.dart';
import '../../providers/notes_provider.dart';

/// Active filter chip index for folder detail.
enum _NoteFilter { all, drafts, finals, imports, files }

/// Screen 2 — FolderDetailScreen (route: /folder/:id)
///
/// Shows folder title, breadcrumb, subfolders, note count, filter chips,
/// and a list of notes pulled from Isar via [notesProvider].
class FolderDetailScreen extends ConsumerStatefulWidget {
  const FolderDetailScreen({super.key, required this.folderId});

  final String folderId;

  @override
  ConsumerState<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends ConsumerState<FolderDetailScreen> {
  _NoteFilter _filter = _NoteFilter.all;
  late final TextEditingController _subFolderController;
  late final TextEditingController _renameController;

  @override
  void initState() {
    super.initState();
    _subFolderController = TextEditingController();
    _renameController = TextEditingController();
  }

  @override
  void dispose() {
    _subFolderController.dispose();
    _renameController.dispose();
    super.dispose();
  }

  int get _id => int.parse(widget.folderId);

  List<Note> _applyFilter(List<Note> notes) {
    switch (_filter) {
      case _NoteFilter.all:
        return notes;
      case _NoteFilter.drafts:
        return notes.where((n) => n.status == NoteStatus.draft).toList();
      case _NoteFilter.finals:
        return notes.where((n) => n.status == NoteStatus.final_).toList();
      case _NoteFilter.imports:
        return notes.where((n) => n.status == NoteStatus.import_).toList();
      case _NoteFilter.files:
        return notes.where((n) => n.type == NoteType.file).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final folderAsync = ref.watch(folderByIdProvider(_id));
    final notesAsync = ref.watch(notesProvider(_id));
    final subFoldersAsync = ref.watch(subFoldersProvider(_id));
    final breadcrumbAsync = ref.watch(folderBreadcrumbProvider(_id));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── App bar ──────────────────────────────────────
          SliverAppBar(
            pinned: true,
            expandedHeight: 140,
            backgroundColor: AppColors.primary,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.pop(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.home_outlined),
                onPressed: () => context.go('/'),
                tooltip: 'Home',
              ),
              IconButton(
                icon: const Icon(Icons.create_new_folder_outlined),
                onPressed: () => _showCreateSubfolderDialog(),
                tooltip: 'New subfolder',
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _showRenameDialog(),
                tooltip: 'Rename folder',
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (v) {
                  if (v == 'delete') _confirmDeleteFolder();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'sort', child: Text('Sort by…')),
                  PopupMenuItem(value: 'delete', child: Text('Delete folder')),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
              title: folderAsync.when(
                data: (folder) {
                  if (folder == null) {
                    return const Text(
                      'Not found',
                      style: TextStyle(fontSize: 16),
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        folder.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${folder.itemCount} item${folder.itemCount == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Text('…', style: TextStyle(fontSize: 16)),
                error: (_, __) =>
                    const Text('Error', style: TextStyle(fontSize: 16)),
              ),
            ),
          ),

          // ── Breadcrumb ────────────────────────────────────
          SliverToBoxAdapter(
            child: breadcrumbAsync.when(
              data: (crumbs) {
                if (crumbs.length <= 1) return const SizedBox.shrink();
                return _BreadcrumbBar(crumbs: crumbs, currentId: _id);
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),

          // ── Subfolders section ────────────────────────────
          subFoldersAsync.when(
            data: (subFolders) {
              if (subFolders.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.folder_outlined,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'SUBFOLDERS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${subFolders.length}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...subFolders.map((f) => _SubfolderTile(folder: f)),
                    ],
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, __) =>
                const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // ── Filter chips ─────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _NoteFilter.values.map((f) {
                    final selected = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: selected,
                        label: Text(_chipLabel(f)),
                        onSelected: (_) => setState(() => _filter = f),
                        selectedColor: AppColors.primary.withValues(
                          alpha: 0.15,
                        ),
                        checkmarkColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontSize: 13,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppColors.primary.withValues(alpha: 0.3)
                              : Colors.grey.shade200,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),

          // ── Note list ────────────────────────────────────
          notesAsync.when(
            data: (notes) {
              final filtered = _applyFilter(notes);
              if (filtered.isEmpty) {
                return SliverFillRemaining(child: _EmptyState(filter: _filter));
              }
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _NoteListTile(note: filtered[index]),
                    childCount: filtered.length,
                  ),
                ),
              );
            },
            loading: () => const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) =>
                SliverFillRemaining(child: Center(child: Text('Error: $e'))),
          ),
        ],
      ),

      // ── FAB ────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/new-entry?folderId=$_id'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add note'),
      ),
    );
  }

  String _chipLabel(_NoteFilter f) {
    switch (f) {
      case _NoteFilter.all:
        return 'All';
      case _NoteFilter.drafts:
        return 'Drafts';
      case _NoteFilter.finals:
        return 'Final';
      case _NoteFilter.imports:
        return 'Imports';
      case _NoteFilter.files:
        return 'Files';
    }
  }

  // ── Dialogs ──────────────────────────────────────────────

  void _showCreateSubfolderDialog() {
    _subFolderController.clear();
    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Subfolder'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: TextField(
          controller: _subFolderController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Subfolder name',
            prefixIcon: Icon(Icons.folder_outlined),
          ),
          onSubmitted: (value) => Navigator.of(ctx).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(_subFolderController.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    ).then((name) async {
      if (!mounted) return;
      if (name != null && name.isNotEmpty) {
        await ref.read(foldersProvider.notifier).add(name, parentId: _id);
        if (!mounted) return; // ← guard #2 after async gap
        await ref.read(foldersProvider.notifier).updateItemCount(_id, 1);
      }
    });
  }

  void _showRenameDialog() {
    final folder = ref.read(folderByIdProvider(_id)).valueOrNull;
    if (folder == null) return;

    _renameController.text = folder.name;
    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Folder'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: TextField(
          controller: _renameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Folder name',
            prefixIcon: Icon(Icons.edit_outlined),
          ),
          onSubmitted: (value) => Navigator.of(ctx).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(_renameController.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    ).then((name) {
      if (!mounted) return;
      if (name != null && name.isNotEmpty) {
        ref.read(foldersProvider.notifier).rename(_id, name);
      }
    });
  }

  void _confirmDeleteFolder() {
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Folder'),
        content: const Text(
          'This will delete the folder, all notes inside it, and all subfolders. This cannot be undone.',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => ctx.pop(true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    ).then((confirmed) async {
      if (confirmed == true && mounted) {
        await ref.read(foldersProvider.notifier).delete(_id);
        if (mounted) context.pop();
      }
    });
  }
}

// ─────────────────────────────────────────────────────────────
//  Private widgets
// ─────────────────────────────────────────────────────────────

/// Breadcrumb navigation bar showing path from root.
class _BreadcrumbBar extends StatelessWidget {
  const _BreadcrumbBar({required this.crumbs, required this.currentId});
  final List<Folder> crumbs;
  final int currentId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Home icon
            GestureDetector(
              onTap: () => context.go('/'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.home_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Home',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Crumbs
            ...crumbs.map((folder) {
              final isCurrent = folder.id == currentId;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: isCurrent
                        ? null
                        : () => context.push('/folder/${folder.id}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        folder.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isCurrent
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isCurrent
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Subfolder row tile.
class _SubfolderTile extends StatelessWidget {
  const _SubfolderTile({required this.folder});
  final Folder folder;

  static const _colors = [
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[folder.id % _colors.length];
    final dateStr = DateFormat('MMM d, y').format(folder.createdAt);

    return GestureDetector(
      onTap: () => context.push('/folder/${folder.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.folder_rounded, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        '${folder.itemCount} item${folder.itemCount == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state when no notes match filter.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});
  final _NoteFilter filter;

  @override
  Widget build(BuildContext context) {
    final msg = filter == _NoteFilter.all
        ? 'No notes yet — tap + to create one'
        : 'No ${_chipLabel(filter).toLowerCase()} notes';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.note_alt_outlined,
            size: 56,
            color: AppColors.textSecondary.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            msg,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  String _chipLabel(_NoteFilter f) {
    switch (f) {
      case _NoteFilter.all:
        return 'All';
      case _NoteFilter.drafts:
        return 'Drafts';
      case _NoteFilter.finals:
        return 'Final';
      case _NoteFilter.imports:
        return 'Imports';
      case _NoteFilter.files:
        return 'Files';
    }
  }
}

/// Individual note row card.
class _NoteListTile extends StatelessWidget {
  const _NoteListTile({required this.note});
  final Note note;

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d, y').format(note.updatedAt);
    final statusColor = _statusColor(note.status);
    final statusLabel = _statusLabel(note.status);
    final isFile = note.type == NoteType.file;
    final isImport = note.type == NoteType.import_;

    return GestureDetector(
      onTap: () => context.push('/folder/${note.folderId}/note/${note.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            // Leading icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (isFile ? _fileColor(note.fileExtension) : statusColor)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isFile
                    ? _fileIcon(note.fileExtension)
                    : isImport
                    ? Icons.upload_file_rounded
                    : Icons.description_outlined,
                color: isFile ? _fileColor(note.fileExtension) : statusColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),

            // Title + meta
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title row
                  Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Meta row
                  Row(
                    children: [
                      // Status / file type badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (isFile
                                      ? _fileColor(note.fileExtension)
                                      : statusColor)
                                  .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isFile
                              ? note.fileExtension.toUpperCase()
                              : statusLabel,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isFile
                                ? _fileColor(note.fileExtension)
                                : statusColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Date
                      Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Size
                      Text(
                        _formatSize(note.sizeKb),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  // Tags row
                  if (note.tags.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: note.tags.map((t) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '#$t',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),

            // Trailing chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  String _formatSize(double kb) {
    if (kb >= 1024) return '${(kb / 1024).toStringAsFixed(1)} MB';
    return '${kb.toStringAsFixed(kb == kb.truncateToDouble() ? 0 : 1)} KB';
  }

  Color _statusColor(NoteStatus s) {
    switch (s) {
      case NoteStatus.draft:
        return const Color(0xFFF59E0B);
      case NoteStatus.final_:
        return const Color(0xFF10B981);
      case NoteStatus.import_:
        return const Color(0xFF6366F1);
    }
  }

  String _statusLabel(NoteStatus s) {
    switch (s) {
      case NoteStatus.draft:
        return 'DRAFT';
      case NoteStatus.final_:
        return 'FINAL';
      case NoteStatus.import_:
        return 'IMPORT';
    }
  }

  IconData _fileIcon(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _fileColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return const Color(0xFFEF4444);
      case 'ppt':
      case 'pptx':
        return const Color(0xFFF97316);
      default:
        return const Color(0xFF6366F1);
    }
  }
}
