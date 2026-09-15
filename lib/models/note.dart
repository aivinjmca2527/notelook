import 'package:isar/isar.dart';

part 'note.g.dart';

/// Status of a note: DRAFT, FINAL, or IMPORT.
enum NoteStatus { draft, final_, import_ }

/// Type of a note entry.
enum NoteType {
  note,
  import_,

  /// A binary file (PDF, PPT, etc.) that can't be edited in-app.
  file,
}

@collection
class Note {
  Id id = Isar.autoIncrement;

  late String title;

  /// Markdown body content (empty for file-type notes).
  String body = '';

  /// Foreign key → Folder.id
  late int folderId;

  /// Freeform tags.
  List<String> tags = [];

  @enumerated
  NoteStatus status = NoteStatus.draft;

  @enumerated
  NoteType type = NoteType.note;

  late DateTime createdAt;

  late DateTime updatedAt;

  int wordCount = 0;

  /// Size of the note in kilobytes.
  double sizeKb = 0;

  /// Absolute path to the imported file on device storage.
  /// Empty string for regular text notes.
  String filePath = '';

  /// File extension without the dot: pdf, pptx, ppt, txt, md.
  /// Empty for regular text notes.
  String fileExtension = '';

  // Add this raw string to hold the extracted text
  String? searchIndex;

  // Add this getter so Isar can build the super-fast search index
  @Index(type: IndexType.value, caseSensitive: false)
  List<String> get searchWords => Isar.splitWords(searchIndex ?? '');
}
