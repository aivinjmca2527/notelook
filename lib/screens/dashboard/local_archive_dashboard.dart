import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/folder.dart';
import '../../models/note.dart';
import '../../providers/folders_provider.dart';
import '../../providers/indexing_provider.dart';
import '../../providers/recent_notes_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/search_provider.dart';

/// Screen 1 — Dashboard (route: /)
///
/// Shows a greeting, search bar, quick-stats row, recent notes
/// carousel, and a 2-column folder grid — all wired to Isar seed data.
class LocalArchiveDashboard extends ConsumerStatefulWidget {
  const LocalArchiveDashboard({super.key});

  @override
  ConsumerState<LocalArchiveDashboard> createState() =>
      _LocalArchiveDashboardState();
}

class _LocalArchiveDashboardState extends ConsumerState<LocalArchiveDashboard> {
  int _navIndex = 0;
  bool _showRecentFolders = false;
  late final TextEditingController _searchController;
  late final TextEditingController _folderNameController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _folderNameController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _folderNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foldersAsync = ref.watch(rootFoldersProvider);
    final recentAsync = ref.watch(recentNotesProvider);
    final recentFoldersAsync = ref.watch(recentFoldersProvider);
    final statsAsync = ref.watch(dashboardStatsProvider);
    final searchQuery = ref.watch(searchProvider);

    // 1. Watch the new search results provider we created in search_provider.dart
    final searchResultsAsync = ref.watch(searchResultsProvider);
    final folderSearchResultsAsync = ref.watch(folderSearchResultsProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──────────────────────────────────────
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Local Archive',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _greeting(),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share Notes',
                onPressed: () => context.push('/share'),
              ),
              Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded),
                    onPressed: () => _showIndexingStatus(),
                  ),
                  if (ref.watch(hasActiveIndexingProvider))
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),

          // ── Search Bar (Always Visible) ──────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: _SearchBar(
                controller: _searchController,
                onChanged: (q) => ref.read(searchProvider.notifier).state = q,
              ),
            ),
          ),

          // ── DYNAMIC UI SWITCH ────────────────────────────
          if (searchQuery.isEmpty) ...[
            // --- STATE 1: DEFAULT DASHBOARD ---
            SliverToBoxAdapter(
              key: const ValueKey('default_dashboard_top'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    // ── Stats row ──────────────────────────
                    statsAsync.when(
                      data: (stats) => _StatsRow(stats: stats),
                      loading: () => const _StatsRowSkeleton(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 28),
                    // ── Recent Notes / Folders ───────────────────────
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              setState(() => _showRecentFolders = false),
                          child: Text(
                            'Recent Notes',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: !_showRecentFolders
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontWeight: !_showRecentFolders
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _showRecentFolders = true),
                          child: Text(
                            'Recent Folders',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: _showRecentFolders
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontWeight: _showRecentFolders
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    !_showRecentFolders
                        ? recentAsync.when(
                            data: (notes) => _RecentNotesCarousel(notes: notes),
                            loading: () => const _RecentNotesSkeleton(),
                            error: (_, __) => const SizedBox.shrink(),
                          )
                        : recentFoldersAsync.when(
                            data: (folders) =>
                                _RecentFoldersCarousel(folders: folders),
                            loading: () => const _RecentNotesSkeleton(),
                            error: (_, __) => const SizedBox.shrink(),
                          ),
                    const SizedBox(height: 28),
                    // ── Folders header ─────────────────────
                    _SectionHeader(
                      title: 'Folders',
                      trailing: '+ New',
                      onTrailingTap: () => _showCreateFolderDialog(),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // ── Folder grid ────────────────────────────────
            foldersAsync.when(
              // Removed the local text filtering, just pass the folders directly
              data: (folders) => _FolderGrid(folders: folders),
              loading: () => const SliverToBoxAdapter(
                key: ValueKey('folders_loading'),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
              error: (e, _) =>
                  SliverToBoxAdapter(child: Center(child: Text('Error: $e'))),
            ),
          ] else ...[
            // --- STATE 2: SEARCH RESULTS ---
            _SearchResultsSliver(
              resultsAsync: searchResultsAsync,
              folderResultsAsync: folderSearchResultsAsync,
              key: const ValueKey('search_results_sliver'),
            ),
          ],

          // Bottom padding so FAB doesn't overlap the last card
          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),

      // ── Bottom nav ─────────────────────────────────────────
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) {
          if (i == 1) {
            context.go('/repository');
            return;
          }
          setState(() => _navIndex = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Repository',
          ),
        ],
      ),

      // ── FAB ────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/new-entry'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New'),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _showCreateFolderDialog() {
    _folderNameController.clear();
    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Folder'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: TextField(
          controller: _folderNameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Folder name',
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
                Navigator.of(ctx).pop(_folderNameController.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    ).then((name) {
      if (name != null && name.isNotEmpty) {
        ref.read(foldersProvider.notifier).add(name);
      }
    });
  }

  void _showIndexingStatus() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final jobs = ref.watch(indexingProvider);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Indexing Status',
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                    if (jobs.any((j) => j.status != IndexJobStatus.running))
                      TextButton(
                        onPressed: () {
                          ref.read(indexingProvider.notifier).clearFinished();
                        },
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (jobs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 40,
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No indexing activity',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  // ponytail: ConstrainedBox caps height, no need for a full-screen sheet
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: jobs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final job = jobs[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: _indexingIcon(job.status),
                          title: Text(
                            job.noteTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            _indexingLabel(job.status, job.error),
                            style: TextStyle(
                              fontSize: 12,
                              color: job.status == IndexJobStatus.failed
                                  ? const Color(0xFFEF4444)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _indexingIcon(IndexJobStatus status) {
    switch (status) {
      case IndexJobStatus.running:
        return const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case IndexJobStatus.done:
        return const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF10B981),
          size: 22,
        );
      case IndexJobStatus.failed:
        return const Icon(
          Icons.error_rounded,
          color: Color(0xFFEF4444),
          size: 22,
        );
    }
  }

  String _indexingLabel(IndexJobStatus status, String? error) {
    switch (status) {
      case IndexJobStatus.running:
        return 'Extracting text…';
      case IndexJobStatus.done:
        return 'Indexed successfully';
      case IndexJobStatus.failed:
        return error ?? 'Failed';
    }
  }
}

// ─────────────────────────────────────────────────────────────
//  Private widgets
// ─────────────────────────────────────────────────────────────

class _SearchBar extends StatefulWidget {
  const _SearchBar({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    setState(() {}); // triggers a clean rebuild when text changes
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: widget.controller,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: 'Search folders & notes…',
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textSecondary,
            size: 22,
          ),
          suffixIcon: widget.controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    widget.controller.clear();
                    widget.onChanged('');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}

/// Three quick-stat cards in a row.
class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          icon: Icons.folder_outlined,
          value: '${stats.folderCount}',
          label: 'Folders',
          color: const Color(0xFF3B82F6),
        ),
        const SizedBox(width: 12),
        _StatCard(
          icon: Icons.note_alt_outlined,
          value: '${stats.noteCount}',
          label: 'Notes',
          color: const Color(0xFF10B981),
        ),
        const SizedBox(width: 12),
        _StatCard(
          icon: Icons.storage_rounded,
          value: stats.formattedSize,
          label: 'Storage',
          color: const Color(0xFFF59E0B),
        ),
      ],
    );
  }
}

class _StatsRowSkeleton extends StatelessWidget {
  const _StatsRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        3,
        (_) => Expanded(
          child: Container(
            height: 88,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }
}

/// Individual stat card.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Section header with optional trailing action.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.trailing,
    this.onTrailingTap,
  });

  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (trailing != null)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTrailingTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                trailing!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Horizontal scrollable list of recent note cards.
class _RecentNotesCarousel extends StatelessWidget {
  const _RecentNotesCarousel({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Text(
            'No notes yet',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return SizedBox(
      height: 138,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: notes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final note = notes[index];
          return _RecentNoteCard(note: note);
        },
      ),
    );
  }
}

class _RecentNotesSkeleton extends StatelessWidget {
  const _RecentNotesSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 138,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Container(
          width: 200,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class _RecentFoldersCarousel extends StatelessWidget {
  const _RecentFoldersCarousel({required this.folders});

  final List<Folder> folders;

  @override
  Widget build(BuildContext context) {
    if (folders.isEmpty) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Text(
            'No folders yet',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    return SizedBox(
      height: 138,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: folders.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) =>
            SizedBox(width: 160, child: _FolderCard(folder: folders[index])),
      ),
    );
  }
}

/// Single recent note card.
class _RecentNoteCard extends StatelessWidget {
  const _RecentNoteCard({required this.note, this.width = 200}); // ADDED WIDTH

  final Note note;
  final double width; // ADDED WIDTH

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d').format(note.updatedAt);
    final statusColor = _statusColor(note.status);
    final statusLabel = _statusLabel(note.status);

    return GestureDetector(
      onTap: () => context.push('/folder/${note.folderId}/note/${note.id}'),
      child: Container(
        width: width, // UPDATED THIS LINE
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Title
            Text(
              note.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            // Footer
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  dateStr,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${note.wordCount} w',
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
    );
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
}

/// 2-column sliver grid of folder cards.
class _FolderGrid extends StatelessWidget {
  const _FolderGrid({required this.folders});

  final List<Folder> folders;

  @override
  Widget build(BuildContext context) {
    if (folders.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.folder_off_outlined,
                  size: 48,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  'No folders found',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 1.05,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _FolderCard(folder: folders[index]),
          childCount: folders.length,
        ),
      ),
    );
  }
}

/// Folder card with icon, name, item count, and date.
class _FolderCard extends StatelessWidget {
  const _FolderCard({required this.folder});

  final Folder folder;

  static const _folderColors = [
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
    final color = _folderColors[folder.id % _folderColors.length];
    final dateStr = DateFormat('MMM d, y').format(folder.createdAt);

    return GestureDetector(
      onTap: () => context.push('/folder/${folder.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Folder icon
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.folder_rounded, color: color, size: 20),
            ),
            const Spacer(),
            // Name
            Text(
              folder.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            // Item count
            Text(
              '${folder.itemCount} item${folder.itemCount == 1 ? '' : 's'}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 6),
            // Date
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    dateStr,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays the deep-text search results for Notes
class _SearchResultsSliver extends StatelessWidget {
  const _SearchResultsSliver({
    super.key,
    required this.resultsAsync,
    required this.folderResultsAsync,
  });

  final AsyncValue<List<Note>> resultsAsync;
  final AsyncValue<List<Folder>> folderResultsAsync;

  @override
  Widget build(BuildContext context) {
    if (resultsAsync.isLoading || folderResultsAsync.isLoading) {
      return const SliverToBoxAdapter(
        key: ValueKey('search_loading'),
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (resultsAsync.hasError) {
      return SliverToBoxAdapter(
        key: const ValueKey('search_error'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(child: Text('Error: ${resultsAsync.error}')),
        ),
      );
    }

    final notes = resultsAsync.valueOrNull ?? [];
    final folders = folderResultsAsync.valueOrNull ?? [];

    if (notes.isEmpty && folders.isEmpty) {
      return SliverToBoxAdapter(
        key: const ValueKey('search_empty'),
        child: Padding(
          padding: const EdgeInsets.only(top: 60),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'No matching documents found.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      key: const ValueKey('search_populated_list'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          if (index < folders.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _FolderCard(folder: folders[index]),
            );
          }
          final note = notes[index - folders.length];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _RecentNoteCard(note: note, width: double.infinity),
          );
        }, childCount: folders.length + notes.length),
      ),
    );
  }
}
