# Flutter Local Archive — Build Skill
/caveman full
## When to load
Load when asked to build screens, providers, Isar collections,
navigation, or any feature of the Local Archive app.

## Screens to build (7 total)

### Screen 1 — LocalArchiveDashboard
AppBar: "Local Archive", blue bg, white text
Below: rounded search bar, placeholder "Search notes..."
Body: 2-col GridView of FolderCard (folder icon · bold name · "X ITEMS")
BottomNav: Dashboard (active) · Activity · +1 New Note

### Screen 2 — FolderDetailScreen
Back arrow · large folder title
Filter chips: ALL (default, blue fill) · DRAFTS · FINAL · IMPORTS
ListView: NoteListTile (bold title · date right · status badge · type subtitle)
FAB bottom-right: + icon

### Screen 3 — NoteReaderScreen
Back arrow · "EDIT" text button top-right
Title: large serif (Georgia)
Metadata: folder chip · word count · file size
Body: flutter_markdown rendered content
Floating pill: "FOCUS MODE" (hides chrome)

### Screen 4 — NewEntrySheet (modal, full height)
Header: X · "New Entry" · Cancel
Segment toggle: Write Note | Import File
Fields: Title · Destination Folder (dropdown) · Tags (optional)
Body: multiline expand · "DRAFTING MODE" label top-right
Footer: full-width blue "Save to Library" button

### Screen 5 — InstitutionalRepositoryScreen
AppBar: "Institutional Repository"
Search: "Search catalog..."
Section: "Departments" + "A-Z DIRECTORY" right
Body: 2-col grid of DepartmentCard (name centered · "X COURSES" bottom)

### Screen 6 — CourseDetailScreen
Back · search icon top-right
Large bold course title
Filter chips: ALL · SYLLABUS · LECTURES · READINGS · ASSIGNMENTS
ListView: CourseDocumentTile (title · date · author · type chip)
New items: left red border accent + red "New" badge

### Screen 7 — DocumentViewerScreen
Back · download icon top-right
Bold title · author · pages · size metadata
Scrollable skeleton placeholder blocks
Pinned blue "Read Fullscreen" pill button
If file type == PDF: render with pdfx PdfView widget
If file type == PPT/PPTX: show file info card + 
  "Open with External App" blue button → open_filex
If open_filex fails: bottom sheet with "No app installed
  to open this file. Install WPS Office or Google Slides."
  + Play Store deep link for WPS Office as suggestion

## Providers (Riverpod)
foldersProvider — AsyncNotifierProvider, full CRUD
notesProvider(folderId) — family, notes per folder
searchProvider — StateProvider<String>
departmentsProvider — list of departments
coursesProvider(departmentId) — family
courseDocumentsProvider(courseId) — family

## Seed data (first launch only)
Folders: ECON 101 (12), Thesis Research (45), Journal (8),
         Reading List (24), Drafts (3)
Notes in ECON 101: Chapter 4 Supply & Demand (DRAFT · Lecture Notes · Oct 12),
  Midterm Study Guide (FINAL · Review Material · Oct 10),
  Mankiw Ch.4 (IMPORT · PDF · Oct 05), Syllabus Fall 2024 (IMPORT · PDF · Sep 01)
Departments: Economics, Computer Science, Philosophy,
             History of Art, Mathematics, Literature