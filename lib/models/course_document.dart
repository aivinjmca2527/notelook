import 'package:isar/isar.dart';

part 'course_document.g.dart';

/// Type of academic document.
enum DocumentType {
  syllabus,
  lecture,
  reading,
  assignment,
}

@collection
class CourseDocument {
  Id id = Isar.autoIncrement;

  late String title;

  /// Foreign key → Course.id
  late int courseId;

  String author = '';

  @enumerated
  DocumentType type = DocumentType.lecture;

  late DateTime publishedAt;

  int pages = 0;

  /// Size of the document in megabytes.
  double sizeMb = 0;

  /// Whether this document was recently added.
  bool isNew = false;
}
