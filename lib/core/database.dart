import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../models/folder.dart';
import '../models/note.dart';
import '../models/department.dart';
import '../models/course.dart';
import '../models/course_document.dart';

late Isar _isarInstance;

/// Synchronous initialization to run before runApp()
Future<void> initIsar() async {
  final dir = await getApplicationDocumentsDirectory();
  _isarInstance = await Isar.open(
    [
      FolderSchema,
      NoteSchema,
      DepartmentSchema,
      CourseSchema,
      CourseDocumentSchema,
    ],
    directory: dir.path,
    name: 'local_archive',
  );
}

/// Instant access to Isar
final isarProvider = Provider<Isar>((ref) => _isarInstance);
