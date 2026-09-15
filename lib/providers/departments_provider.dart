import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/department.dart';

/// Lists all departments, sorted alphabetically.
final departmentsProvider =
    AsyncNotifierProvider<DepartmentsNotifier, List<Department>>(
  DepartmentsNotifier.new,
);

class DepartmentsNotifier extends AsyncNotifier<List<Department>> {
  Isar get _isar => ref.read(isarProvider);

  @override
  Future<List<Department>> build() => _fetchAll();

  Future<List<Department>> _fetchAll() {
    return _isar.departments.where().sortByName().findAll();
  }

  /// Add a new department.
  Future<void> add(String name) async {
    final dept = Department()
      ..name = name
      ..courseCount = 0;

    await _isar.writeTxn(() => _isar.departments.put(dept));
    state = AsyncData(await _fetchAll());
  }

  /// Delete a department by id.
  Future<void> delete(int id) async {
    await _isar.writeTxn(() => _isar.departments.delete(id));
    state = AsyncData(await _fetchAll());
  }
}
