import 'package:isar/isar.dart';

part 'department.g.dart';

@collection
class Department {
  Id id = Isar.autoIncrement;

  late String name;

  /// Denormalized count of courses in this department.
  int courseCount = 0;
}
