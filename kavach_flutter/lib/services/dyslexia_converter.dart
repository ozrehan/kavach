import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

/// Dyslexia converter extraction + transform helpers. Pure Dart so
/// they are unit-tested: PPTX slide text, PDF text layer, sentence
/// simplification, key-word detection, and a simple cream PDF export.

String _xmlUnescape(String s) => s
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

/// Extracts text from a .pptx (zip of slide XML). Slides in order,
/// each headed "Slide N".
String extractPptxText(Uint8List bytes) {
  try {
    final archive = ZipDecoder().decodeBytes(bytes);
    final slides =
        archive.files
            .where(
              (f) =>
                  f.isFile &&
                  RegExp(r'ppt/slides/slide\d+\.xml$').hasMatch(f.name),
            )
            .toList()
          ..sort((a, b) {
            int num(String n) =>
                int.parse(RegExp(r'slide(\d+)').firstMatch(n)!.group(1)!);
            return num(a.name).compareTo(num(b.name));
          });
    final out = <String>[];
    for (var i = 0; i < slides.length; i++) {
      final xml = utf8.decode(slides[i].content, allowMalformed: true);
      final texts = RegExp(r'<a:t>([^<]*)</a:t>')
          .allMatches(xml)
          .map((m) => _xmlUnescape(m.group(1)!).trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (texts.isNotEmpty) out.add('Slide ${i + 1}. ${texts.join(' ')}');
    }
    return out.join('\n\n');
  } catch (_) {
    return '';
  }
}

String _pdfUnescape(String s) => s
    .replaceAll(r'\(', '(')
    .replaceAll(r'\)', ')')
    .replaceAll(r'\\', r'\')
    .replaceAll(r'\n', ' ')
    .replaceAll(r'\r', ' ');

/// Extracts the text layer of a PDF locally: Tj/TJ strings from raw
/// and FlateDecode streams. Scanned/image PDFs return '' and need
/// Gemini vision with a saved key.
String extractPdfText(Uint8List bytes) {
  final chunks = <String>[];
  void harvest(String content) {
    for (final m in RegExp(r'\((?:\\.|[^()\\])*\)\s*Tj').allMatches(content)) {
      final raw = m.group(0)!;
      chunks.add(_pdfUnescape(raw.substring(1, raw.lastIndexOf(')'))));
    }
    for (final m in RegExp(r'\[((?:\\.|[^\]])*)\]\s*TJ').allMatches(content)) {
      final parts = RegExp(r'\((?:\\.|[^()\\])*\)')
          .allMatches(m.group(1)!)
          .map(
            (p) =>
                _pdfUnescape(p.group(0)!.substring(1, p.group(0)!.length - 1)),
          )
          .join();
      if (parts.trim().isNotEmpty) chunks.add(parts);
    }
  }

  try {
    final latin = latin1.decode(bytes, allowInvalid: true);
    harvest(latin);
    // Inflate FlateDecode streams and harvest those too.
    var index = 0;
    while (true) {
      final start = latin.indexOf('stream', index);
      if (start < 0) break;
      var dataStart = start + 6;
      if (dataStart < latin.length && latin[dataStart] == '\r') dataStart++;
      if (dataStart < latin.length && latin[dataStart] == '\n') dataStart++;
      final end = latin.indexOf('endstream', dataStart);
      if (end < 0) break;
      index = end + 9;
      try {
        final inflated = const ZLibDecoder().decodeBytes(
          bytes.sublist(dataStart, end),
        );
        harvest(latin1.decode(inflated, allowInvalid: true));
      } catch (_) {
        // Not a flate stream; skip.
      }
    }
  } catch (_) {
    return '';
  }
  final text = chunks.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  // Garbage guard: mostly non-letter output means no real text layer.
  if (text.isEmpty) return '';
  final letters = text.replaceAll(RegExp(r'[^A-Za-z]'), '').length;
  return letters / text.length > 0.5 ? text : '';
}

/// Breaks long sentences into short ones at commas and joining
/// words, so each line is easy to follow.
String simplifySentences(String text) {
  final sentences = text
      .replaceAll(RegExp(r'\s+'), ' ')
      .split(RegExp(r'(?<=[.!?])\s+'));
  final out = <String>[];
  for (final sentence in sentences) {
    final s = sentence.trim();
    if (s.isEmpty) continue;
    if (s.split(' ').length <= 16) {
      out.add(s);
      continue;
    }
    final parts = s.split(RegExp(r',\s+|\s+(?:and|but|which|because)\s+'));
    for (final part in parts) {
      final p = part.trim().replaceAll(RegExp(r'[.!?]+$'), '');
      if (p.isNotEmpty) out.add('$p.');
    }
  }
  return out.join(' ');
}

/// Words to bold in the reader: numbers, Capitalised names, and
/// long important words.
bool isKeyWord(String word) {
  final clean = word.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  if (clean.isEmpty) return false;
  if (RegExp(r'\d').hasMatch(clean)) return true;
  if (clean.length >= 8) return true;
  return clean.length >= 4 &&
      clean[0] == clean[0].toUpperCase() &&
      clean.substring(1) == clean.substring(1).toLowerCase();
}

/// Builds a simple dyslexia-friendly PDF: cream page, large text,
/// wide line spacing, short lines. Pure Dart, no plugin.
Uint8List buildEasyPdf(String text, {double fontSize = 20}) {
  final words = text.trim().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  final lines = <String>[];
  for (var i = 0; i < words.length; i += 7) {
    final end = i + 7 > words.length ? words.length : i + 7;
    lines.add(words.sublist(i, end).join(' '));
  }
  String esc(String s) =>
      s.replaceAll('\\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
  final content = StringBuffer()
    ..writeln('0.996 0.973 0.906 rg 0 0 595 842 re f')
    ..writeln('BT /F1 ${fontSize.toStringAsFixed(0)} Tf 0.12 0.16 0.2 rg');
  var y = 780.0;
  for (final line in lines.take(28)) {
    content.writeln('56 ${y.toStringAsFixed(0)} Td (${esc(line)}) Tj -56 0 Td');
    y -= fontSize * 1.9;
    if (y < 60) break;
  }
  content.writeln('ET');
  final stream = content.toString();
  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
    '<< /Length ${stream.length} >>\nstream\n$stream'
        'endstream',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.writeln('${i + 1} 0 obj\n${objects[i]}\nendobj');
  }
  final xref = pdf.length;
  pdf.writeln('xref\n0 ${objects.length + 1}');
  pdf.writeln('0000000000 65535 f ');
  for (final o in offsets) {
    pdf.writeln('${o.toString().padLeft(10, '0')} 00000 n ');
  }
  pdf.writeln(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF',
  );
  return Uint8List.fromList(latin1.encode(pdf.toString()));
}
