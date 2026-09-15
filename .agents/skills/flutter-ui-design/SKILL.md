# Flutter UI Design — Local Archive

/caveman full

## When to load
Load when building any widget, screen, or UI component.

## Layout patterns

### Dashboard grid
2-col GridView, crossAxisSpacing 12, mainAxisSpacing 12
FolderCard: white card, border-radius 12, folder icon top-center (blue #1A3DA8),
bold name center, "X ITEMS" muted caption below

### NoteListTile
Row: left = column(bold title, row(status badge + type subtitle))
     right = muted date
Status badge: outlined chip, 11px caps, DRAFT · FINAL · IMPORT
Divider between each tile, no card wrapper

### Filter chips
Selected: filled #1A3DA8 white text
Unselected: outlined, transparent bg, dark text
Horizontal scroll row, no wrapping

### NoteReaderScreen
Title: Georgia or serif fallback, 28px, weight 600
Metadata row: folder chip (outlined) · bullet · word count · bullet · size
Body: flutter_markdown, 16px, line-height 1.7
Blockquote: left blue border, italic gray text
FOCUS MODE: floating dark pill, bottom-center, caps label + expand icon

### NewEntrySheet
Segment toggle: Write Note | Import File — left active = white bg elevated,
                right inactive = gray bg flat
All fields: outlined border style, blue focus color #1A3DA8
Body textarea: expands to fill remaining space
Save button: full width, blue #1A3DA8, 16px white caps, save icon left

### CourseDocumentTile
Normal: no left border
New item: 3px solid red (#DC2626) left border accent, red "New" badge right
Author: 12px muted · type chip outlined

### DocumentViewerScreen
Skeleton blocks: gray #E5E7EB rounded rectangles, varying widths
                 simulating text lines and a figure placeholder
Read Fullscreen: dark (#111827) pill, white text, bottom-center pinned

## Bottom nav
3 items: Dashboard (home icon) · Activity (calendar icon) · +1 New Note
Active: #1A3DA8 icon + label · Inactive: #6B7280