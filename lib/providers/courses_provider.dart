import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/course.dart';

/// Family provider — returns courses for a given departmentId.
///
/// Usage: `ref.watch(coursesProvider(departmentId))`
final coursesProvider =
    AsyncNotifierProvider.family<CoursesNotifier, List<Course>, int>(
  CoursesNotifier.new,
);

class CoursesNotifier extends FamilyAsyncNotifier<List<Course>, int> {
  Isar get _isar => ref.read(isarProvider);

  int get _departmentId => arg;

  @override
  Future<List<Course>> build(int departmentId) => _fetchAll();

  Future<List<Course>> _fetchAll() {
    return _isar.courses
        .filter()
        .departmentIdEqualTo(_departmentId)
        .sortByName()
        .findAll();
  }

  /// Add a new course to this department.
  Future<void> add(String name) async {
    final course = Course()
      ..name = name
      ..departmentId = _departmentId
      ..documentCount = 0;

    await _isar.writeTxn(() => _isar.courses.put(course));
    state = AsyncData(await _fetchAll());
  }

  /// Delete a course.
  Future<void> delete(int id) async {
    await _isar.writeTxn(() => _isar.courses.delete(id));
    state = AsyncData(await _fetchAll());
  }
}
