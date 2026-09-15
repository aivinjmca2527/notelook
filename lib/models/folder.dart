import 'package:isar/isar.dart';

part 'folder.g.dart';

@collection
class Folder {
  Id id = Isar.autoIncrement;

  late String name;

  late DateTime createdAt;

  /// Parent folder id. 0 means root-level (Isar doesn't index null well).
  int parentId = 0;

  /// Denormalized count — kept in sync on note add/delete.
  int itemCount = 0;

  @ignore
  String path = '';
}
