import 'dart:async';

import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/dyslexia_converter.dart';
import '../services/scan_service.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';
import 'scan_page.dart';

/// Splits text into short lines (max [wordsPerLine] words) so words
/// do not look jumbled. Pure helper, unit-tested.
List<String> easyReadLines(String text, {int wordsPerLine = 6}) {
  final words = text.trim().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return const [];
  final lines = <String>[];
  for (var i = 0; i < words.length; i += wordsPerLine) {
    final end = i + wordsPerLine > words.length
        ? words.length
        : i + wordsPerLine;
    lines.add(words.sublist(i, end).join(' '));
  }
  return lines;
}

/// Spelling help: "medicine" -> "m e d i c i n e".
String spellWord(String word) {
  final clean = word.replaceAll(RegExp(r'[^A-Za-z]'), '');
  return clean.split('').join(' ');
}

/// Dyslexia Easy Reader: cream background, large font, wide letter
/// and word spacing, short lines, line ruler, read aloud with
/// replay and slower speed, tap-a-word spelling help. Replaces the
/// old History tab.
class DyslexiaPage extends StatefulWidget {
  const DyslexiaPage({super.key});
  @override
  State<DyslexiaPage> createState() => _DyslexiaPageState();
}

class _DyslexiaPageState extends State<DyslexiaPage> {
  static const cream = Color(0xFFFFF8E7);
  static const ink = Color(0xFF1F2933);
  static const teal = Color(0xFF0B6B6B);
  static const ruler = Color(0xFFFFE9A8);

  final _controller = TextEditingController(
    text:
        'Reading should be easy. '
        'Paste any text here. '
        'Kavach reads it aloud, slowly and clearly.',
  );
  double _fontSize = 28;
  double _letterSpacing = 1.4;
  double _lineHeight = 1.7;
  bool _simplify = true;
  bool _converting = false;
  String _status = '';
  int _rulerLine = 0;
  String _spelling = '';

  String get _displayText =>
      _simplify ? simplifySentences(_controller.text) : _controller.text;
  List<String> get _lines => easyReadLines(_displayText);
  List<String> get _words => _controller.text
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.replaceAll(RegExp(r'[^A-Za-z]'), '').length >= 3)
      .toSet()
      .take(24)
      .toList();

  @override
  void initState() {
    super.initState();
    _loadFont();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadFont() async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getDouble('dyslexiaFontSize');
      if (saved != null && mounted) setState(() => _fontSize = saved);
    } catch (_) {}
  }

  Future<void> _setFont(double size) async {
    setState(() => _fontSize = size.clamp(20, 44));
    try {
      final p = await SharedPreferences.getInstance();
      await p.setDouble('dyslexiaFontSize', _fontSize);
    } catch (_) {}
  }

  Future<void> _read({double? rate}) =>
      voiceService.speak(_controller.text, settings.language, rate: rate);

  void _moveRuler(int delta) {
    final lines = _lines;
    if (lines.isEmpty) return;
    setState(
      () => _rulerLine = (_rulerLine + delta).clamp(0, lines.length - 1),
    );
    unawaited(voiceService.speak(lines[_rulerLine], settings.language));
  }

  Future<void> _upload() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'pptx', 'png', 'jpg', 'jpeg', 'txt'],
      );
      if (file == null) return;
      setState(() {
        _converting = true;
        _status = 'Converting ${file.name}...';
      });
      final ext = (file.extension ?? '').toLowerCase();
      final bytes = await file.readAsBytes();
      var text = '';
      if (ext == 'pptx') {
        text = extractPptxText(bytes);
      } else if (ext == 'pdf') {
        text = extractPdfText(bytes);
        if (text.isEmpty) {
          text = await scanService.extractFileText(
            bytes,
            'application/pdf',
            language: settings.language,
          );
        }
      } else if (ext == 'txt') {
        text = String.fromCharCodes(bytes);
      } else {
        text = await scanService.extractFileText(
          bytes,
          ext == 'png' ? 'image/png' : 'image/jpeg',
          language: settings.language,
        );
      }
      if (!mounted) return;
      setState(() {
        _converting = false;
        _rulerLine = 0;
        if (text.trim().isNotEmpty) {
          _controller.text = text.trim();
          _status = 'Converted ${file.name}. Easy text is ready below.';
        } else {
          _status =
              'Could not extract text from ${file.name}. Scanned '
              'files need your Gemini API key saved on Home.';
        }
      });
      if (text.trim().isNotEmpty) {
        unawaited(
          voiceService.speak(
            'Converted. Easy text is ready.',
            settings.language,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _converting = false;
          _status = 'Upload failed. Try another file.';
        });
      }
    }
  }

  Future<void> _downloadPdf() async {
    final pdf = buildEasyPdf(_displayText, fontSize: _fontSize - 6);
    final uri = Uri.dataFromBytes(pdf, mimeType: 'application/pdf');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => _status = 'PDF download not available here. Use Copy.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines;
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.menu_book_outlined, size: 36, color: teal),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Easy Reader',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'For dyslexia: big letters, wide spacing, '
                    'short lines. Paste text or scan it.',
                    style: TextStyle(fontSize: 17, color: Color(0xFF5B6B7F)),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _controller,
                    maxLines: 4,
                    style: const TextStyle(fontSize: 19, color: ink),
                    decoration: InputDecoration(
                      hintText: 'Paste or type text here',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onChanged: (_) => setState(() => _rulerLine = 0),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 60,
                    child: FilledButton.icon(
                      onPressed: _converting ? null : _upload,
                      style: FilledButton.styleFrom(
                        backgroundColor: ink,
                        textStyle: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_outlined, size: 28),
                      label: Text(
                        _converting
                            ? 'Converting...'
                            : 'Upload image / PDF / PPT',
                      ),
                    ),
                  ),
                  if (_status.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        _status,
                        style: const TextStyle(fontSize: 16, color: ink),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ScanPage(),
                            ),
                          ),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Scan text'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filledTonal(
                        onPressed: () => _setFont(_fontSize - 2),
                        icon: const Icon(Icons.text_decrease),
                        tooltip: 'Smaller letters',
                      ),
                      IconButton.filledTonal(
                        onPressed: () => _setFont(_fontSize + 2),
                        icon: const Icon(Icons.text_increase),
                        tooltip: 'Bigger letters',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: lines.isEmpty
                        ? const Text(
                            'Your easy text will appear here.',
                            style: TextStyle(fontSize: 20, color: ink),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < lines.length; i++)
                                InkWell(
                                  onTap: () {
                                    setState(() => _rulerLine = i);
                                    unawaited(
                                      voiceService.speak(
                                        lines[i],
                                        settings.language,
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == _rulerLine
                                          ? ruler
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: RichText(
                                      text: TextSpan(
                                        children: [
                                          for (final word in lines[i].split(
                                            ' ',
                                          ))
                                            TextSpan(
                                              text: '$word ',
                                              style: TextStyle(
                                                fontFamilyFallback: const [
                                                  'Lexend',
                                                  'OpenDyslexic',
                                                  'Verdana',
                                                ],
                                                fontSize: _fontSize,
                                                height: _lineHeight,
                                                letterSpacing: _letterSpacing,
                                                wordSpacing: 7,
                                                fontWeight: isKeyWord(word)
                                                    ? FontWeight.w900
                                                    : FontWeight.w600,
                                                color: ink,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _moveRuler(-1),
                          icon: const Icon(Icons.arrow_upward),
                          label: const Text('Previous line'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _moveRuler(1),
                          icon: const Icon(Icons.arrow_downward),
                          label: const Text('Next line'),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    title: const Text(
                      'Simplify long sentences',
                      style: TextStyle(fontSize: 18, color: ink),
                    ),
                    value: _simplify,
                    onChanged: (v) => setState(() {
                      _simplify = v;
                      _rulerLine = 0;
                    }),
                  ),
                  Text(
                    'Letter spacing: ${_letterSpacing.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 17, color: ink),
                  ),
                  Slider(
                    value: _letterSpacing,
                    min: 0,
                    max: 4,
                    divisions: 8,
                    onChanged: (v) => setState(() => _letterSpacing = v),
                  ),
                  Text(
                    'Line spacing: ${_lineHeight.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 17, color: ink),
                  ),
                  Slider(
                    value: _lineHeight,
                    min: 1.2,
                    max: 2.4,
                    divisions: 6,
                    onChanged: (v) => setState(() => _lineHeight = v),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _downloadPdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Download PDF'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _displayText),
                            );
                            if (mounted) {
                              setState(
                                () => _status = 'Easy text copied.',
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_outlined),
                          label: const Text('Copy text'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 68,
                    child: FilledButton.icon(
                      onPressed: _read,
                      style: FilledButton.styleFrom(
                        backgroundColor: teal,
                        textStyle: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.volume_up_outlined, size: 30),
                      label: const Text('Read aloud'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _read,
                          icon: const Icon(Icons.replay),
                          label: const Text('Replay'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _read(rate: 0.3),
                          icon: const Icon(Icons.slow_motion_video_outlined),
                          label: const Text('Slower'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: voiceService.stop,
                          icon: const Icon(Icons.stop_outlined),
                          label: const Text('Stop'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Spelling help — tap a word',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_spelling.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _spelling,
                        style: TextStyle(
                          fontSize: _fontSize - 4,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w700,
                          color: teal,
                        ),
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final word in _words)
                        ActionChip(
                          label: Text(
                            word,
                            style: const TextStyle(fontSize: 18),
                          ),
                          onPressed: () {
                            final spelled = spellWord(word);
                            setState(() => _spelling = spelled);
                            unawaited(
                              voiceService.speak(
                                '$spelled. $word',
                                settings.language,
                                rate: 0.35,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
