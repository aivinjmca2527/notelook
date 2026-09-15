import 'package:isar/isar.dart';

import '../models/department.dart';

/// Seeds the database with institutional data on first launch.
///
/// Only departments are seeded — user creates their own folders & notes.
Future<void> seedIfEmpty(Isar isar) async {
  final deptCount = await isar.departments.count();
  if (deptCount > 0) return; // already seeded

  await isar.writeTxn(() async {
    final departments = [
      Department()..name = 'Economics'..courseCount = 8,
      Department()..name = 'Computer Science'..courseCount = 12,
      Department()..name = 'Philosophy'..courseCount = 5,
      Department()..name = 'History of Art'..courseCount = 6,
      Department()..name = 'Mathematics'..courseCount = 10,
      Department()..name = 'Literature'..courseCount = 7,
    ];
    await isar.departments.putAll(departments);
  });
}
