# NoteLook SDG Project Content

## Project Description

NoteLook is an offline-first academic note-taking and document management app for Android. It helps students and researchers store, organize, and search their notes and imported documents without relying on internet connectivity.

Key project capabilities:

- Create and manage hierarchical folders for notes.
- Write and edit notes using markdown formatting.
- Import PDFs, PPTX slides, Markdown, and text files.
- Extract searchable text from imported documents.
- Perform fast full-text search across notes and documents.
- Keep all data stored locally on the device for privacy and reliability.

## SDG Goal

**SDG 4: Quality Education**

NoteLook contributes to Quality Education by making academic study materials easier to organize, find, and review. It supports students in managing learning resources and helps maintain focused study workflows even when internet access is unavailable.

## Work Completed

- Designed and implemented a mobile app using Flutter and Dart.
- Built a local data storage layer with Isar database for notes, folders, and course-related documents.
- Added folder CRUD operations for organizing notes hierarchically.
- Developed note CRUD with markdown support and metadata handling.
- Implemented file import and text extraction for PDFs, PPTX, MD, and TXT files.
- Created a hybrid search engine with indexed word lookup and substring fallback.
- Ensured app navigation using GoRouter and state management via Riverpod.
- Supported offline-first operation so users can access their notes anywhere.

## Technology Used

- Flutter 3.x
- Dart programming language
- Riverpod for state management
- Isar local database
- GoRouter for app navigation
- Syncfusion PDF tools for PDF text extraction and viewing
- `file_picker` for selecting local files
- `path_provider` for device storage access
- `archive` for PPTX extraction
- `open_filex` for opening external files
- `flutter_markdown` for note rendering
- `intl` for formatting and localization support

## Proof of Work Done

- Working Android app built in Flutter.
- Local database schema with collections for `Folder`, `Note`, `Department`, `Course`, and `CourseDocument`.
- File content extraction pipeline using Dart isolates for responsive performance.
- Search provider with real-time debounce and rapid query results.
- Navigation router covering dashboard, folder detail, note screen, and document viewer.
- Persistent data stored entirely on-device, no network dependency required.

## Relevant Information

- NoteLook is designed for academic users who need offline access to notes and study materials.
- The app can be used in classrooms, libraries, campuses, or any area with limited connectivity.
- By making imported documents searchable, the app reduces study friction and helps learners review content faster.
- Future enhancements could include synchronization, advanced tagging, OCR for scanned notes, and export features.
