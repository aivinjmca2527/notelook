import 'package:isar/isar.dart';

part 'course.g.dart';

@collection
class Course {
  Id id = Isar.autoIncrement;

  late String name;

  /// Foreign key → Department.id
  late int departmentId;

  /// Denormalized document count.
  int documentCount = 0;
}
