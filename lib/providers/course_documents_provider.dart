import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/course_document.dart';

/// Family provider — returns documents for a given courseId.
///
/// Usage: `ref.watch(courseDocumentsProvider(courseId))`
final courseDocumentsProvider = AsyncNotifierProvider.family<
    CourseDocumentsNotifier, List<CourseDocument>, int>(
  CourseDocumentsNotifier.new,
);

class CourseDocumentsNotifier
    extends FamilyAsyncNotifier<List<CourseDocument>, int> {
  Isar get _isar => ref.read(isarProvider);

  int get _courseId => arg;

  @override
  Future<List<CourseDocument>> build(int courseId) => _fetchAll();

  Future<List<CourseDocument>> _fetchAll() {
    return _isar.courseDocuments
        .filter()
        .courseIdEqualTo(_courseId)
        .sortByPublishedAtDesc()
        .findAll();
  }

  /// Add a new document to this course.
  Future<void> add({
    required String title,
    String author = '',
    DocumentType type = DocumentType.lecture,
    int pages = 0,
    double sizeMb = 0,
    bool isNew = true,
  }) async {
    final doc = CourseDocument()
      ..title = title
      ..courseId = _courseId
      ..author = author
      ..type = type
      ..publishedAt = DateTime.now()
      ..pages = pages
      ..sizeMb = sizeMb
      ..isNew = isNew;

    await _isar.writeTxn(() => _isar.courseDocuments.put(doc));
    state = AsyncData(await _fetchAll());
  }

  /// Delete a document.
  Future<void> delete(int id) async {
    await _isar.writeTxn(() => _isar.courseDocuments.delete(id));
    state = AsyncData(await _fetchAll());
  }
}
