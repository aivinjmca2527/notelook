import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/theme.dart';

import '../../models/folder.dart';
import '../../models/note.dart';
import '../../providers/folders_provider.dart';
import '../../providers/indexing_provider.dart';
import '../../providers/notes_provider.dart';

/// Possible entry modes.
enum _EntryMode { import_, write }

/// Screen 4 — NewEntrySheet (route: /new-entry)
///
/// Full-height modal with:
///   • Header: close (X) + "New Entry" + Cancel
///   • SegmentedButton toggle: Write Note | Import File
///   • Fields: Title, Destination Folder (dropdown), Tags
///   • Body: multiline textarea with live word count badge
///   • Footer: full-width primary Save button
///
/// On save → creates Note via [notesProvider], bumps folder itemCount,
/// and pops back to previous screen.
class NewEntrySheet extends ConsumerStatefulWidget {
  const NewEntrySheet({super.key});

  @override
  ConsumerState<NewEntrySheet> createState() => _NewEntrySheetState();
}

class _NewEntrySheetState extends ConsumerState<NewEntrySheet>
    with SingleTickerProviderStateMixin {
  // ── Controllers ─────────────────────────────────────────────
  late final TextEditingController _titleCtrl;
  late final TextEditingController _tagsCtrl;
  late final TextEditingController _bodyCtrl;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  // ── State ───────────────────────────────────────────────────
  _EntryMode _mode = _EntryMode.import_;
  int? _selectedFolderId;
  int _wordCount = 0;
  bool _isSaving = false;
  String? _importedFileName;
  String? _importedFileContent;
  // For binary file imports (PDF, PPT, etc.)
  String? _importedFilePath;
  String? _importedFileExtension;
  double _importedFileSizeKb = 0;
  bool _foldersInitialized = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController()..addListener(_onFieldChanged);
    _tagsCtrl = TextEditingController()..addListener(_onFieldChanged);
    _bodyCtrl = TextEditingController()..addListener(_onBodyChanged);

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _tagsCtrl.dispose();
    _bodyCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  /// Rebuild when title/tags change so save button reactivity works.
  void _onFieldChanged() => setState(() {});

  void _onBodyChanged() {
    final text = _bodyCtrl.text;
    final count = text.trim().isEmpty
        ? 0
        : text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (count != _wordCount) {
      setState(() => _wordCount = count);
    }
  }

  bool get _isFileImport =>
      _importedFilePath != null && _importedFileExtension != null;

  // Add this helper method to your _NewEntrySheetState class
  String _calculateFullPath(Folder folder, List<Folder> allFolders) {
    if (folder.parentId == 0) return folder.name;

    List<String> pathParts = [folder.name];
    int currentParentId = folder.parentId;

    // Traverse up the tree (with a safety limit to prevent infinite loops)
    int depth = 0;
    while (currentParentId != 0 && depth < 20) {
      try {
        final parent = allFolders.firstWhere((f) => f.id == currentParentId);
        pathParts.insert(0, parent.name);
        currentParentId = parent.parentId;
      } catch (e) {
        // Parent not found, break the loop
        break;
      }
      depth++;
    }

    return pathParts.join(' / ');
  }

  void _enforceValidFolder(
    List<Folder> folders,
    TextEditingController controller,
  ) {
    final input = controller.text.trim().toLowerCase();

    // 1. If the user clears the search bar entirely, remove the selected folder
    if (input.isEmpty) {
      if (_selectedFolderId != null) {
        setState(() => _selectedFolderId = null);
      }
      return;
    }

    // 2. Check if what they typed matches a real folder
    final matchingFolder = folders
        .where(
          (f) => f.name.toLowerCase() == input || f.path.toLowerCase() == input,
        )
        .firstOrNull;

    if (matchingFolder != null) {
      if (_selectedFolderId != matchingFolder.id) {
        setState(() => _selectedFolderId = matchingFolder.id);
      }
    } else {
      // 3. Invalid text typed. Revert to the *currently* selected folder,
      // or if none is selected, wipe the text completely.
      if (_selectedFolderId != null) {
        final currentFolder = folders.firstWhere(
          (f) => f.id == _selectedFolderId,
        );
        controller.text = currentFolder.name;
      } else {
        controller.text = '';
      }
    }
  }

  // ── Build ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final foldersAsync = ref.watch(foldersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Segment toggle ────────────────────
                      _buildSegmentToggle(),
                      const SizedBox(height: 20),

                      // ── Title ─────────────────────────────
                      _buildTextField(
                        controller: _titleCtrl,
                        hint: 'Title',
                        icon: Icons.title_rounded,
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 14),

                      // ── Folder picker ─────────────────────
                      foldersAsync.when(
                        data: (folders) => _buildFolderDropdown(folders),
                        loading: () => _buildFieldSkeleton(),
                        error: (_, __) => _buildFieldSkeleton(),
                      ),
                      const SizedBox(height: 14),

                      // ── Tags ──────────────────────────────
                      _buildTextField(
                        controller: _tagsCtrl,
                        hint: 'Tags (comma-separated, optional)',
                        icon: Icons.label_outline_rounded,
                      ),
                      const SizedBox(height: 14),

                      // ── Mode-specific content ─────────────
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _mode == _EntryMode.write
                            ? _buildBodyField()
                            : _buildImportSection(),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Save button ───────────────────────────────
              _buildSaveFooter(),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  Widget builders
  // ─────────────────────────────────────────────────────────────

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        tooltip: 'Close',
        onPressed: () => context.pop(),
      ),
      title: const Text('New Entry'),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildSegmentToggle() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _segmentButton(
            label: 'Import File',
            icon: Icons.upload_file_rounded,
            isSelected: _mode == _EntryMode.import_,
            onTap: () => setState(() => _mode = _EntryMode.import_),
          ),
          const SizedBox(width: 4),
          _segmentButton(
            label: 'Write Note',
            icon: Icons.edit_note_rounded,
            isSelected: _mode == _EntryMode.write,
            onTap: () => setState(() => _mode = _EntryMode.write),
          ),
        ],
      ),
    );
  }

  Widget _segmentButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool autofocus = false,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        textCapitalization: textCapitalization,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildFolderDropdown(List<Folder> folders) {
    // ── CRASH FIX: Handle empty folders gracefully ──────────────────
    if (folders.isEmpty) {
      // Clear any dangling selection
      if (_selectedFolderId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          setState(() => _selectedFolderId = null);
        });
      }

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.redAccent,
              size: 20,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'No folders exist. Please create a folder first.',
                style: TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    // ── NORMAL LOGIC ────────────────────────────────────────────────
    // Calculate and assign paths for all folders in memory
    for (var folder in folders) {
      folder.path = _calculateFullPath(folder, folders);
    }

    // Auto-select first folder once during init if nothing is selected
    if (!_foldersInitialized && folders.isNotEmpty) {
      _foldersInitialized = true;
      _selectedFolderId ??= folders.first.id;
    }

    // Find initial folder safely (it can be null now if they clear the text box)
    final initialFolder = _selectedFolderId != null
        ? folders.firstWhere(
            (f) => f.id == _selectedFolderId,
            orElse: () => folders.first,
          )
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Autocomplete<Folder>(
            // Handle null initial value safely
            initialValue: initialFolder != null
                ? TextEditingValue(text: initialFolder.name)
                : const TextEditingValue(),
            displayStringForOption: (Folder option) => option.name,

            optionsBuilder: (TextEditingValue textEditingValue) {
              if (textEditingValue.text.isEmpty) {
                return folders;
              }
              final query = textEditingValue.text.toLowerCase();
              return folders.where((Folder folder) {
                return folder.path.toLowerCase().contains(query) ||
                    folder.name.toLowerCase().contains(query);
              });
            },

            onSelected: (Folder selection) {
              setState(() => _selectedFolderId = selection.id);
              FocusScope.of(context).unfocus();
            },

            fieldViewBuilder:
                (context, controller, focusNode, onFieldSubmitted) {
                  return Focus(
                    onFocusChange: (hasFocus) {
                      if (!hasFocus) {
                        _enforceValidFolder(folders, controller);
                      }
                    },
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        hintText: 'Search Destination Folder...',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        suffixIcon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textSecondary,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      onSubmitted: (String value) {
                        _enforceValidFolder(folders, controller);
                        onFieldSubmitted();
                      },
                    ),
                  );
                },

            optionsViewBuilder: (context, onSelected, options) {
              return Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 8.0,
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.surface,
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: 250,
                      maxWidth: constraints.maxWidth,
                    ),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final Folder option = options.elementAt(index);
                        return InkWell(
                          onTap: () => onSelected(option),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        AppColors.textPrimary ?? Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  option.path,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBodyField() {
    return Column(
      key: const ValueKey('write_mode'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Body header with word count
        Row(
          children: [
            Icon(
              Icons.article_outlined,
              size: 16,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              'Content',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: 0.5,
              ),
            ),
            const Spacer(),
            // Word count badge
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: Container(
                key: ValueKey(_wordCount),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$_wordCount word${_wordCount == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Text area
        Container(
          height: 240,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Stack(
            children: [
              TextField(
                controller: _bodyCtrl,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: 'Start writing your note…',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
              ),
              Positioned(
                top: 10,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'DRAFT',
                    style: TextStyle(
                      color: const Color(0xFFF59E0B),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImportSection() {
    return Column(
      key: const ValueKey('import_mode'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Info card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF6366F1).withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF6366F1),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import a file',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Supports PDF, PPT/PPTX, TXT, and MD files.',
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

        // Pick file button / selected file display
        if (_importedFileName != null) ...[
          _buildSelectedFileCard(),
        ] else ...[
          _buildPickFileButton(),
        ],
      ],
    );
  }

  Widget _buildPickFileButton() {
    return GestureDetector(
      onTap: _pickFile,
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.2),
            width: 1.5,
            strokeAlign: BorderSide.strokeAlignInside,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.cloud_upload_outlined,
                color: AppColors.primary,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tap to select file',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'PDF, PPT, TXT, MD supported',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFileCard() {
    final ext = _importedFileExtension?.toUpperCase() ?? '';
    final isBinary = _isFileImport;
    final color = isBinary
        ? _fileColor(_importedFileExtension ?? '')
        : const Color(0xFF10B981);
    final icon = isBinary
        ? _fileIcon(_importedFileExtension ?? '')
        : Icons.description_outlined;
    final sizeStr = _importedFileSizeKb >= 1024
        ? '${(_importedFileSizeKb / 1024).toStringAsFixed(1)} MB'
        : '${_importedFileSizeKb.toStringAsFixed(0)} KB';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _importedFileName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        ext,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      sizeStr,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Remove file button
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
            onPressed: () {
              setState(() {
                _importedFileName = null;
                _importedFileContent = null;
                _importedFilePath = null;
                _importedFileExtension = null;
                _importedFileSizeKb = 0;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSaveFooter() {
    final canSave =
        _titleCtrl.text.trim().isNotEmpty &&
        _selectedFolderId != null &&
        (_mode == _EntryMode.write
            ? _bodyCtrl.text.trim().isNotEmpty
            : (_importedFileContent != null || _importedFilePath != null));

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
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: canSave ? 1.0 : 0.5,
        child: ElevatedButton.icon(
          onPressed: canSave && !_isSaving ? _save : null,
          icon: _isSaving
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_rounded, size: 20),
          label: Text(_isSaving ? 'Saving…' : 'Save to Library'),
        ),
      ),
    );
  }

  Widget _buildFieldSkeleton() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  Actions
  // ─────────────────────────────────────────────────────────────

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'md', 'pdf', 'ppt', 'pptx'],
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;
    if (file.path == null) return;

    final ext = file.extension?.toLowerCase() ?? '';
    final fileSizeKb = (file.size / 1024).ceilToDouble();

    if (ext == 'txt' || ext == 'md') {
      // Text file — read content
      final content = await File(file.path!).readAsString();
      setState(() {
        _importedFileName = file.name;
        _importedFileContent = content;
        _importedFilePath = null;
        _importedFileExtension = ext;
        _importedFileSizeKb = fileSizeKb;
        if (_titleCtrl.text.trim().isEmpty) {
          _titleCtrl.text = file.name.replaceAll(
            RegExp(r'\.(txt|md)$', caseSensitive: false),
            '',
          );
        }
      });
    } else {
      // Binary file (PDF, PPT, PPTX) — copy to app storage
      final appDir = await getApplicationDocumentsDirectory();
      final destPath = '${appDir.path}/imports/${file.name}';
      final destDir = Directory('${appDir.path}/imports');
      if (!await destDir.exists()) {
        await destDir.create(recursive: true);
      }
      await File(file.path!).copy(destPath);

      setState(() {
        _importedFileName = file.name;
        _importedFileContent = null;
        _importedFilePath = destPath;
        _importedFileExtension = ext;
        _importedFileSizeKb = fileSizeKb;
        if (_titleCtrl.text.trim().isEmpty) {
          _titleCtrl.text = file.name.replaceAll(
            RegExp(r'\.(pdf|ppt|pptx)$', caseSensitive: false),
            '',
          );
        }
      });
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final title = _titleCtrl.text.trim();
      final folderId = _selectedFolderId!;
      final tags = _tagsCtrl.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      // Save note, then enqueue background indexing for binary files.
      if (_mode == _EntryMode.write) {
        // Text note — searchIndex is just the body, instant.
        await ref
            .read(notesProvider(folderId).notifier)
            .add(
              title: title,
              body: _bodyCtrl.text,
              searchIndex: _bodyCtrl.text,
              tags: tags,
              status: NoteStatus.draft,
              type: NoteType.note,
            );
      } else if (_isFileImport) {
        // Binary file — save now, index in background.
        final noteId = await ref
            .read(notesProvider(folderId).notifier)
            .add(
              title: title,
              body: '',
              tags: tags,
              status: NoteStatus.import_,
              type: NoteType.file,
              filePath: _importedFilePath!,
              fileExtension: _importedFileExtension!,
            );
        // ponytail: disabled background text extraction for uploaded documents as requested
        // ref.read(indexingProvider.notifier).enqueue(
        //   noteId: noteId,
        //   noteTitle: title,
        //   filePath: _importedFilePath!,
        //   fileExtension: _importedFileExtension!,
        // );
      } else {
        // Text file import (.txt, .md) — content already read, use as index.
        final content = _importedFileContent ?? '';
        await ref
            .read(notesProvider(folderId).notifier)
            .add(
              title: title,
              body: content,
              searchIndex: content,
              tags: tags,
              status: NoteStatus.import_,
              type: NoteType.import_,
            );
      }

      // Bump folder item count
      await ref.read(foldersProvider.notifier).updateItemCount(folderId, 1);

      if (mounted) {
        // Show success feedback
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _mode == _EntryMode.write
                        ? 'Note saved to library'
                        : 'File imported successfully',
                  ),
                ),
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
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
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

  // ─────────────────────────────────────────────────────────────
  //  File type helpers
  // ─────────────────────────────────────────────────────────────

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
        return const Color(0xFF10B981);
    }
  }
}
