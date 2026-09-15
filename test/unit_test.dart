import 'package:flutter_test/flutter_test.dart';
import 'package:notelook/models/folder.dart';
import 'package:notelook/models/note.dart';
import 'package:notelook/models/department.dart';
import 'package:notelook/models/course.dart';
import 'package:notelook/models/course_document.dart';

void main() {
  test('UT-1: Folder hierarchy & parent-child creation', () {
    final parentFolder = Folder()
      ..name = 'Semester 1'
      ..createdAt = DateTime(2026, 8, 1)
      ..itemCount = 3;

    final childFolder = Folder()
      ..name = 'Data Structures'
      ..parentId = 1
      ..createdAt = DateTime(2026, 8, 2)
      ..itemCount = 8;

    expect(parentFolder.name, 'Semester 1');
    expect(parentFolder.parentId, 0);
    expect(childFolder.parentId, 1);
    expect(childFolder.itemCount, 8);
  });

  test('UT-2: Note status transitions & type assignment', () {
    final note = Note()
      ..title = 'B-Trees and AVL Trees'
      ..body = 'Balanced binary search trees maintain O(log n) height.'
      ..folderId = 10
      ..status = NoteStatus.draft
      ..type = NoteType.note;

    expect(note.status, NoteStatus.draft);
    expect(note.type, NoteType.note);

    note.status = NoteStatus.final_;
    expect(note.status, NoteStatus.final_);

    note.type = NoteType.file;
    note.filePath = '/storage/emulated/0/Download/trees.pdf';
    note.fileExtension = 'pdf';
    expect(note.type, NoteType.file);
    expect(note.fileExtension, 'pdf');
  });

  test('UT-3: Tag list filtering & tag assignment', () {
    final note = Note()
      ..title = 'Graph Theory Notes'
      ..tags = ['dijkstra', 'algorithms', 'cs201'];

    expect(note.tags.length, 3);
    expect(note.tags.contains('dijkstra'), isTrue);

    note.tags.add('graph');
    expect(note.tags.length, 4);

    note.tags.remove('cs201');
    expect(note.tags.contains('cs201'), isFalse);
  });

  test('UT-4: Search index text tokenization', () {
    final note = Note()
      ..title = 'Operating Systems Memory Management'
      ..searchIndex = 'Virtual memory paging segmentation TLB cache hit';

    final searchIndexLower = note.searchIndex?.toLowerCase() ?? '';
    expect(searchIndexLower.contains('virtual'), isTrue);
    expect(searchIndexLower.contains('paging'), isTrue);
    expect(searchIndexLower.contains('tlb'), isTrue);
  });

  test('UT-5: Department & Course relationship hierarchy', () {
    final dept = Department()
      ..id = 1
      ..name = 'Department of Computer Applications'
      ..courseCount = 6;

    final course = Course()
      ..id = 102
      ..name = 'Object Oriented Software Engineering'
      ..departmentId = 1
      ..documentCount = 15;

    expect(dept.courseCount, 6);
    expect(course.departmentId, dept.id);
    expect(course.documentCount, 15);
  });

  test('UT-6: CourseDocument model attributes & new badge', () {
    final doc = CourseDocument()
      ..id = 501
      ..title = 'Agile & Scrum Methodology Notes'
      ..courseId = 102
      ..author = 'Prof. Mini Punnoose'
      ..type = DocumentType.lecture
      ..pages = 42
      ..sizeMb = 3.8
      ..isNew = true;

    expect(doc.title, contains('Agile'));
    expect(doc.type, DocumentType.lecture);
    expect(doc.pages, 42);
    expect(doc.isNew, isTrue);
  });
}
