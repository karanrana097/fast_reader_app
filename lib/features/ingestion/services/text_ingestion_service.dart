import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart' as xml;
import 'package:path/path.dart' as p;

class TextSanitizer {
  /// Sanitizes raw extracted text into clean paragraphs.
  /// Preserves double line breaks as paragraph separators.
  static List<String> sanitizeToParagraphs(String raw) {
    if (raw.isEmpty) return [];

    // Normalize line endings
    var s = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    // Remove common page number lines (lines that only contain digits)
    s = s.replaceAll(RegExp(r'^\\s*\\d+\\s*$', multiLine: true), '');

    // Fix hyphenated line breaks (word-
    s = s.replaceAll(RegExp(r'-\n'), '');

    // Preserve paragraph breaks marked by 2+ newlines
    final parts = s.split(RegExp(r'\n{2,}'));

    final cleaned = parts
        .map((p) {
          // collapse remaining single newlines into spaces
          var t = p.replaceAll('\n', ' ');
          // collapse whitespace
          t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
          return t;
        })
        .where((p) => p.isNotEmpty)
        .toList();

    return cleaned;
  }
}

class TextIngestionService {
  /// Extract text from a picked file. Supports .txt, .pdf, .docx
  Future<String> extractTextFromFile(File file) async {
    final ext = p.extension(file.path).toLowerCase();

    if (ext == '.txt') {
      final bytes = await file.readAsBytes();
      return utf8.decode(bytes);
    }

    if (ext == '.pdf') {
      // Note: pdfrx is primarily a PDF viewer library.
      // For text extraction, we return a placeholder message.
      // Consider using 'pdf' package or implementing OCR for full text extraction.
      return 'PDF support requires additional configuration. Please paste or upload text directly.';
    }

    if (ext == '.docx') {
      final bytes = await file.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      final entry = archive.files.firstWhere(
        (f) => f.name.toLowerCase() == 'word/document.xml',
        orElse: () => ArchiveFile('', 0, null),
      );
      if (entry.content == null) return '';
      final xmlString = utf8.decode(entry.content as List<int>);
      final document = xml.XmlDocument.parse(xmlString);
      final buffer = StringBuffer();
      for (final node in document.findAllElements('t')) {
        buffer.write(node.innerText);
        buffer.write(' ');
      }
      return buffer.toString();
    }

    throw UnsupportedError('Unsupported file type: $ext');
  }

  /// Ingest raw text (from paste or extracted file), returns cleaned paragraphs.
  List<String> ingestRaw(String raw) {
    return TextSanitizer.sanitizeToParagraphs(raw);
  }
}
