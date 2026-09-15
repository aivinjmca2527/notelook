# Local Archive — Flutter App
/caveman full

## Project
Offline-first academic notes & document management app for Android.
Flutter 3.x · Riverpod · Isar · go_router · Android only · no web.

## Stack
- State: Riverpod (AsyncNotifierProvider, NotifierProvider, StateProvider)
- DB: Isar (collections: Folder, Note, Department, Course, CourseDocument)
- Nav: go_router
- Packages: file_picker, path_provider, flutter_markdown, intl
- No custom fonts (APK size), no raster PNGs, vector assets only
- syncfusion_flutter_pdfviewer (pure Dart PDF rendering)
- open_filex (external app intent)
- url_launcher (Play Store fallback link)
## Design tokens
- Primary: #1A3DA8 · Background: #F2F3F7 · Surface: #FFFFFF
- Text primary: #111827 · Text secondary: #6B7280
- Material 3, custom ColorScheme, system font

## Routes
/ → LocalArchiveDashboard
/folder/:id → FolderDetailScreen
/folder/:folderId/note/:noteId → NoteReaderScreen
/new-entry → NewEntrySheet (modal bottom sheet)
/repository → InstitutionalRepositoryScreen
/repository/course/:id → CourseDetailScreen
/repository/course/:courseId/doc/:docId → DocumentViewerScreen

## Models
Folder: id, name, createdAt, itemCount
Note: id, title, body, folderId, tags[], status(DRAFT|FINAL|IMPORT),
      type(note|import), createdAt, updatedAt, wordCount, sizeKb
Department: id, name, courseCount
Course: id, name, departmentId, documentCount
CourseDocument: id, title, courseId, author,
                type(SYLLABUS|LECTURE|READING|ASSIGNMENT),
                publishedAt, pages, sizeMb, isNew

## APK rules
Always: --split-per-abi · minifyEnabled true · shrinkResources true
Never: embed binary files in Isar · bundle raster icons · add unnecessary packages

## Phase
Phase 1 = fully offline. No Firebase, no auth, no network calls.


## File handling
PDF: render in-app using syncfusion_flutter_pdfviewer package → DocumentViewerScreen
PPT/PPTX: open externally via open_filex (Android intent)
All other imports: open_filex fallback
If open_filex returns NoAppToOpenFile error: show bottom sheet
with message "No app found to open this file" + "Open with..." 
button that triggers Android chooser intent manually via
url_launcher with androidAlwaysShowChooser: true