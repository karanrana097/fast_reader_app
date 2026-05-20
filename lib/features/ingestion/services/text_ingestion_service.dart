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
      // PDF support requires additional native/library support
      return 'PDF File Selected\n\n'
          'To use this PDF, please:\n\n'
          '1. Copy the text from the PDF and paste it here\n'
          '2. Use an online PDF-to-text converter\n'
          '3. Save the PDF content as a .txt file\n\n'
          'Current file: ${p.basename(file.path)}\n'
          'Size: ${(await file.length()) ~/ 1024} KB\n\n'
          'Please convert this file to text format and try again.';
    }

    if (ext == '.docx') {
      final bytes = await file.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      final entry = archive.files.firstWhere(
        (f) => f.name.toLowerCase() == 'word/document.xml',
        orElse: () => ArchiveFile('', 0, []),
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
