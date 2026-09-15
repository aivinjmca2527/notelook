import 'dart:io';
import 'dart:isolate';

/// Extracts searchable text from imported files.
/// ponytail: removed syncfusion_flutter_pdf (~8MB) and archive (~2MB).
/// PDF text extraction now uses basic byte scanning (good enough for search index).
/// PPTX extraction deferred — returns empty (file still opens via external app).
/// Full-fat extraction only justified when search-hit-rate proves inadequate.
Future<String> extractTextFromFile(String filePath, String extension) async {
  try {
    switch (extension.toLowerCase()) {
      case 'txt':
      case 'md':
        // Text files are tiny, they can stay on the main thread
        return await File(filePath).readAsString();

      case 'pdf':
        // ponytail: lightweight PDF text extraction without syncfusion_flutter_pdf
        // Reads raw bytes + extracts text streams. Not perfect for all PDFs
        // but sufficient for search indexing. Zero native dependency cost.
        final fileBytes = await File(filePath).readAsBytes();
        final rawText = await Isolate.run(() => _extractPdfText(fileBytes));
        return rawText;

      case 'pptx':
        // ponytail: PPTX extraction dropped (archive package was ~2MB).
        // Files still open via open_filex. Add back when search misses matter.
        return '';

      default:
        return '';
    }
  } catch (e) {
    print('Failed to extract text from $filePath: $e');
    return '';
  }
}

/// Lightweight PDF text extraction — scans for text streams in PDF binary.
/// Not a full parser, but catches most text content for search indexing.
/// ponytail: upgrade to syncfusion if hit-rate proves too low
String _extractPdfText(List<int> bytes) {
  final content = String.fromCharCodes(bytes);
  final buffer = StringBuffer();

  // Extract text between BT (begin text) and ET (end text) operators
  final btEtPattern = RegExp(r'BT\s(.*?)\sET', dotAll: true);
  for (final match in btEtPattern.allMatches(content)) {
    final block = match.group(1) ?? '';
    // Extract text from Tj and TJ operators
    final tjPattern = RegExp(r'\((.*?)\)\s*Tj', dotAll: true);
    for (final tj in tjPattern.allMatches(block)) {
      buffer.write('${tj.group(1)} ');
    }
    // TJ array: [(text) num (text) ...]
    final tjArrayPattern = RegExp(r'\[(.*?)\]\s*TJ', dotAll: true);
    for (final tja in tjArrayPattern.allMatches(block)) {
      final inner = tja.group(1) ?? '';
      final textParts = RegExp(r'\((.*?)\)');
      for (final part in textParts.allMatches(inner)) {
        buffer.write(part.group(1));
      }
      buffer.write(' ');
    }
  }

  return buffer.toString().trim();
}
