# NoteLook Project Presentation

---

## Slide 1: Title

**NoteLook**

Offline-first academic notes & document manager for Android.

- Built with Flutter
- Local file storage and search
- Fast note creation and PDF/text import

---

## Slide 2: Problem Statement

Students and researchers need a reliable way to store, organize, and search academic notes and documents without depending on the internet.

- Notes are often scattered across apps and folders.
- Imported PDFs, slides, and text files are hard to search.
- Offline access is essential for study sessions and campus conditions.

---

## Slide 3: Solution Overview

**NoteLook solves this by providing:**

- Local note-taking with folder organization
- Import of PDFs, PPTX, Markdown, and text files
- Full-text search across notes and imported documents
- Offline-first data storage using on-device database

---

## Slide 4: Core Features

- Hierarchical folder structure
- Note creation, editing, and markdown rendering
- File import and text extraction
- Search across titles, bodies, and imported content
- Latest notes and quick access dashboard

---

## Slide 5: User Flow

1. Open the app and see the dashboard
2. Create a new folder or note
3. Import documents from local storage
4. View or edit notes inside folders
5. Search and find content instantly

---

## Slide 6: Architecture

**Key architecture components:**

- Flutter + Dart UI layer
- Riverpod state management
- Isar local database
- GoRouter navigation
- Isolate-based document text extraction

---

## Slide 7: Data Model

**Primary collections:**

- `Folder` — hierarchical folders with item counts
- `Note` — note content, metadata, file references, and search index
- `Department`, `Course`, `CourseDocument` — institutional repository data

---

## Slide 8: Search and Indexing

- Uses an on-device hybrid search engine
- `searchIndex` stores extracted text for imported files
- `searchWords` index enables fast word lookup
- Fallback substring search covers additional matches

---

## Slide 9: File Handling

Supported file types:

- PDF (in-app view + text extraction)
- PPTX (import and text extraction)
- TXT / MD (direct import)

Processing strategy:

- Heavy extraction runs in Dart isolates to keep UI responsive
- File data is referenced from device storage
- Extracted text is stored in local database for search

---

## Slide 10: Technical Stack

- Flutter 3.x
- Dart
- Riverpod
- Isar
- GoRouter
- Syncfusion PDF and PDF viewer
- file_picker, path_provider, open_filex, archive, flutter_markdown

---

## Slide 11: Offline-first Benefits

- Works without internet
- Data stays on the device
- Fast access to notes and imported documents
- Privacy-preserving storage model

---

## Slide 12: Why NoteLook?

- Designed for academic use
- Combines note-taking and digital document management
- Makes imported files searchable and easy to organize
- Great for students, researchers, and classroom study

---

## Slide 13: Future Enhancements

Possible next steps:

- Sync support across devices
- Tags and advanced filters
- OCR for image-based documents
- Dark mode and theme customization
- Export notes and documents in multiple formats

---

## Slide 14: Call to Action

**NoteLook is ready to support offline study workflows and academic document management.**

- Try it on Android
- Review the folder and note experience
- Validate search across imported documents

---

## Slide 15: Contact / Q&A

Questions?

- Project: `notelook`
- Platform: Android
- Framework: Flutter
