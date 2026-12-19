import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/services/dyslexia_converter.dart';

void main() {
  test('extracts PPTX slide text in order', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'ppt/slides/slide2.xml',
          '<p:sld><a:t>Second slide</a:t><a:t>500 rupees</a:t></p:sld>',
        ),
      )
      ..addFile(
        ArchiveFile.string(
          'ppt/slides/slide1.xml',
          '<p:sld><a:t>First &amp; title</a:t></p:sld>',
        ),
      );
    final bytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final text = extractPptxText(bytes);
    expect(text, contains('Slide 1. First & title'));
    expect(text, contains('Slide 2. Second slide 500 rupees'));
    expect(text.indexOf('Slide 1'), lessThan(text.indexOf('Slide 2')));
  });

  test('extracts PDF text layer Tj strings', () {
    final pdf = latin1.encode(
      '%PDF-1.4\nstream\nBT (Take medicine daily) Tj '
      '(500 rupees) Tj ET\nendstream\n%%EOF',
    );
    expect(extractPdfText(Uint8List.fromList(pdf)), contains('medicine'));
  });

  test('scanned PDF with no text layer returns empty', () {
    final pdf = latin1.encode('%PDF-1.4\nstream\n\x00\x01\x02\nendstream');
    expect(extractPdfText(Uint8List.fromList(pdf)), isEmpty);
  });

  test('simplifies long sentences', () {
    final out = simplifySentences(
      'The patient should take one tablet in the morning, '
      'and drink plenty of water, because the medicine works '
      'better when the stomach is not empty at all.',
    );
    expect(out.split('.').length, greaterThan(2));
  });

  test('key words: numbers and long words bold', () {
    expect(isKeyWord('500'), isTrue);
    expect(isKeyWord('medicine'), isTrue);
    expect(isKeyWord('the'), isFalse);
  });

  test('builds a valid cream PDF', () {
    final pdf = buildEasyPdf('Take medicine at 9 in the morning');
    expect(latin1.decode(pdf.take(8).toList()), startsWith('%PDF-1.4'));
    expect(latin1.decode(pdf), contains('medicine'));
  });
}
