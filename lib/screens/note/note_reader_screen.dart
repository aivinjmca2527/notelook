import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../models/note.dart';
import '../../providers/note_by_id_provider.dart';
import '../../providers/folder_by_id_provider.dart';
import '../../providers/notes_provider.dart';
import '../../providers/folders_provider.dart';

/// Screen 3 — NoteReaderScreen (route: /folder/:folderId/note/:noteId)
///
/// Full note viewer with:
///   • AppBar: back arrow + title + edit/delete actions
///   • Header: note title, status badge, metadata chips
///   • Body: rendered markdown (read) or editable TextField (edit)
///   • Focus mode: distraction-free reading toggle
///   • Tags row at bottom
class NoteReaderScreen extends ConsumerStatefulWidget {
  const NoteReaderScreen({
    super.key,
    required this.folderId,
    required this.noteId,
  });

  final String folderId;
  final String noteId;

  @override
  ConsumerState<NoteReaderScreen> createState() => _NoteReaderScreenState();
}

class _NoteReaderScreenState extends ConsumerState<NoteReaderScreen>
    with SingleTickerProviderStateMixin {
  bool _isEditing = false;
  bool _isFocusMode = false;
  bool _isSaving = false;

  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController();
    _bodyCtrl = TextEditingController();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  int get _folderId => int.parse(widget.folderId);
  int get _noteId => int.parse(widget.noteId);

  @override
  Widget build(BuildContext context) {
    final noteAsync = ref.watch(noteByIdProvider(_noteId));
    final folderAsync = ref.watch(folderByIdProvider(_folderId));

    return noteAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: const Text('Loading…'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: const Text('Error'),
        ),
        body: Center(child: Text('Could not load note: $e')),
      ),
      data: (note) {
        if (note == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.pop(),
              ),
              title: const Text('Not Found'),
            ),
            body: const Center(child: Text('Note not found.')),
          );
        }

        // Seed controllers on first data load
        if (_titleCtrl.text.isEmpty && note.title.isNotEmpty) {
          _titleCtrl.text = note.title;
          _bodyCtrl.text = note.body;
        }

        final folderName = folderAsync.valueOrNull?.name ?? 'Folder';

        if (_isFocusMode) {
          return _buildFocusMode(note);
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _buildAppBar(context, note),
          body: FadeTransition(
            opacity: _fadeAnim,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Title ────────────────────────────
                        _isEditing
                            ? _buildEditableTitle()
                            : _buildReadTitle(note),
                        const SizedBox(height: 14),

                        // ── Metadata row ────────────────────
                        _buildMetadataRow(note, folderName),
                        const SizedBox(height: 8),

                        // ── Tags ────────────────────────────
                        if (note.tags.isNotEmpty) ...[
                          _buildTagsRow(note),
                          const SizedBox(height: 16),
                        ] else
                          const SizedBox(height: 8),

                        // ── Divider ─────────────────────────
                        Container(height: 1, color: Colors.grey.shade200),
                        const SizedBox(height: 16),

                        // ── Body ────────────────────────────
                        note.type == NoteType.file
                            ? _buildFileViewer(note)
                            : _isEditing
                            ? _buildEditableBody()
                            : _buildMarkdownBody(note),
                      ],
                    ),
                  ),
                ),

                // ── Save bar (edit mode) ──────────────────
                if (_isEditing) _buildSaveBar(note),
              ],
            ),
          ),

          // ── Focus mode pill ──────────────────────────────
          floatingActionButton: _isEditing || note.type == NoteType.file
              ? null
              : FloatingActionButton.small(
                  onPressed: () => setState(() => _isFocusMode = true),
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.visibility_rounded, size: 20),
                ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  AppBar
  // ─────────────────────────────────────────────────────────────

  AppBar _buildAppBar(BuildContext context, Note note) {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () {
          if (_isEditing) {
            _cancelEdit(note);
          } else {
            context.pop();
          }
        },
      ),
      title: Text(_isEditing ? 'Editing' : 'Note'),
      actions: _isEditing
          ? [
              TextButton(
                onPressed: () => _cancelEdit(note),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ]
          : [
              if (note.type != NoteType.file)
                IconButton(
                  icon: const Icon(Icons.edit_rounded, size: 20),
                  tooltip: 'Edit',
                  onPressed: () => setState(() => _isEditing = true),
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(note),
              ),
              const SizedBox(width: 4),
            ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  Read-mode widgets
  // ─────────────────────────────────────────────────────────────

  Widget _buildReadTitle(Note note) {
    return Text(
      note.title,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.3,
      ),
    );
  }

  Widget _buildMetadataRow(Note note, String folderName) {
    final dateStr = DateFormat('MMM d, y · h:mm a').format(note.updatedAt);
    final statusColor = _statusColor(note.status);
    final statusLabel = _statusLabel(note.status);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
              letterSpacing: 0.6,
            ),
          ),
        ),
        // Folder chip
        _metaChip(Icons.folder_outlined, folderName),
        // Word count
        _metaChip(Icons.text_snippet_outlined, '${note.wordCount} words'),
        // Size
        _metaChip(
          Icons.storage_rounded,
          '${note.sizeKb.toStringAsFixed(1)} KB',
        ),
        // Date
        _metaChip(Icons.access_time_rounded, dateStr),
      ],
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagsRow(Note note) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: note.tags.map((tag) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '#$tag',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMarkdownBody(Note note) {
    if (note.body.trim().isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.article_outlined,
                size: 48,
                color: AppColors.textSecondary.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
              Text(
                'This note is empty',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return MarkdownBody(
      data: note.body,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: const TextStyle(
          fontSize: 15,
          height: 1.7,
          color: AppColors.textPrimary,
        ),
        h1: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        h2: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        h3: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        code: TextStyle(
          fontSize: 13,
          backgroundColor: AppColors.primary.withValues(alpha: 0.06),
          color: AppColors.primary,
          fontFamily: 'monospace',
        ),
        codeblockDecoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(10),
        ),
        codeblockPadding: const EdgeInsets.all(14),
        blockquoteDecoration: BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.primary, width: 3)),
        ),
        blockquotePadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        listBullet: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.grey.shade300, width: 1),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  File viewer (PDF / PPT / other)
  // ─────────────────────────────────────────────────────────────

  Widget _buildFileViewer(Note note) {
    final ext = note.fileExtension.toLowerCase();
    final filePath = note.filePath;
    final fileExists = filePath.isNotEmpty && File(filePath).existsSync();

    if (!fileExists) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 12),
              Text(
                'File not found on device',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                filePath,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // File info card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _fileColor(ext).withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _fileColor(ext).withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _fileColor(ext).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_fileIcon(ext), color: _fileColor(ext), size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ext.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _fileColor(ext),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${note.sizeKb >= 1024 ? '${(note.sizeKb / 1024).toStringAsFixed(1)} MB' : '${note.sizeKb.toStringAsFixed(0)} KB'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Action buttons
        if (ext == 'pdf') ...[
          // PDF: open in-app fullscreen viewer
          _fileActionButton(
            label: 'View PDF',
            icon: Icons.picture_as_pdf_rounded,
            color: _fileColor(ext),
            onTap: () => _openPdfViewer(note),
          ),
          const SizedBox(height: 10),
          _fileActionButton(
            label: 'Open with External App',
            icon: Icons.open_in_new_rounded,
            color: AppColors.textSecondary,
            outlined: true,
            onTap: () => _openWithExternalApp(filePath),
          ),
        ] else ...[
          // PPT/PPTX/other: open externally
          _fileActionButton(
            label: 'Open with External App',
            icon: Icons.open_in_new_rounded,
            color: _fileColor(ext),
            onTap: () => _openWithExternalApp(filePath),
          ),
        ],
      ],
    );
  }

  Widget _fileActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool outlined = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPdfViewer(Note note) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            _PdfViewerPage(filePath: note.filePath, title: note.title),
      ),
    );
  }

  Future<void> _openWithExternalApp(String filePath) async {
    final result = await OpenFilex.open(filePath);
    if (result.type == ResultType.noAppToOpen && mounted) {
      _showNoAppBottomSheet(filePath);
    }
  }

  void _showNoAppBottomSheet(String filePath) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: Color(0xFFEF4444),
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No app found to open this file',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Install WPS Office or Google Slides to open this file type.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      // WPS Office Play Store link
                      final uri = Uri.parse(
                        'https://play.google.com/store/apps/details?id=cn.wps.moffice_eng',
                      );
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.shop_rounded, size: 18),
                    label: const Text('Get WPS Office'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      // Android chooser intent
                      final uri = Uri.file(filePath);
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open with…'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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

  // ─────────────────────────────────────────────────────────────
  //  Edit-mode widgets
  // ─────────────────────────────────────────────────────────────

  Widget _buildEditableTitle() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: TextField(
        controller: _titleCtrl,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        decoration: const InputDecoration(
          hintText: 'Note title',
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildEditableBody() {
    return Container(
      constraints: const BoxConstraints(minHeight: 300),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: TextField(
        controller: _bodyCtrl,
        maxLines: null,
        style: const TextStyle(
          fontSize: 14,
          height: 1.6,
          color: AppColors.textPrimary,
          fontFamily: 'monospace',
        ),
        decoration: const InputDecoration(
          hintText: 'Write your note in Markdown…',
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(14),
        ),
      ),
    );
  }

  Widget _buildSaveBar(Note note) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Status toggle
          GestureDetector(
            onTap: () => _cycleStatus(note),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _statusColor(note.status).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _statusColor(note.status).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 8, color: _statusColor(note.status)),
                  const SizedBox(width: 6),
                  Text(
                    _statusLabel(note.status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(note.status),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Save button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : () => _saveEdits(note),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded, size: 18),
              label: Text(_isSaving ? 'Saving…' : 'Save Changes'),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  Focus mode
  // ─────────────────────────────────────────────────────────────

  Widget _buildFocusMode(Note note) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Scrollable content
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 60, 28, 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  MarkdownBody(
                    data: note.body,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: const TextStyle(
                        fontSize: 16,
                        height: 1.8,
                        color: AppColors.textPrimary,
                      ),
                      h1: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      h2: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      h3: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      code: TextStyle(
                        fontSize: 14,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.06,
                        ),
                        color: AppColors.primary,
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      codeblockPadding: const EdgeInsets.all(16),
                      blockquoteDecoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: AppColors.primary, width: 3),
                        ),
                      ),
                      blockquotePadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                    ),
                  ),
                ],
              ),
            ),

            // Exit focus mode pill — top-right
            Positioned(
              top: 12,
              right: 16,
              child: GestureDetector(
                onTap: () => setState(() => _isFocusMode = false),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Exit Focus',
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
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  Actions
  // ─────────────────────────────────────────────────────────────

  void _cancelEdit(Note note) {
    _titleCtrl.text = note.title;
    _bodyCtrl.text = note.body;
    setState(() => _isEditing = false);
  }

  void _cycleStatus(Note note) {
    final next =
        NoteStatus.values[(note.status.index + 1) % 2]; // cycle draft ↔ final_
    note.status = next;
    setState(() {});
  }

  Future<void> _saveEdits(Note note) async {
    setState(() => _isSaving = true);
    try {
      note.title = _titleCtrl.text.trim();
      note.body = _bodyCtrl.text;
      await ref.read(notesProvider(_folderId).notifier).updateNote(note);
      // Refresh single-note provider
      ref.invalidate(noteByIdProvider(_noteId));
      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Note updated'),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Note'),
        content: Text('Delete "${note.title}"? This cannot be undone.'),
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
    );

    if (confirmed == true && mounted) {
      await ref.read(notesProvider(_folderId).notifier).delete(_noteId);
      await ref.read(foldersProvider.notifier).updateItemCount(_folderId, -1);
      if (mounted) context.pop();
    }
  }

  // ─────────────────────────────────────────────────────────────
  //  Helpers
  // ─────────────────────────────────────────────────────────────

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

/// Fullscreen PDF viewer using syncfusion_flutter_pdfviewer.
class _PdfViewerPage extends StatefulWidget {
  const _PdfViewerPage({required this.filePath, required this.title});
  final String filePath;
  final String title;

  @override
  State<_PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<_PdfViewerPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SfPdfViewer.file(
        File(widget.filePath),
      ),
    );
  }
}
