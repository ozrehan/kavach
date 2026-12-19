import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/api_keys.dart';
import '../services/scan_service.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';

/// Scan Camera, exactly like the user's design. Scans EVERYTHING —
/// medicine, notice, bill, signboard, book, currency, QR, product
/// label, object or surroundings — Gemini vision with the saved key,
/// OCR fallback, read aloud in English, voice follow-up questions.
/// Live Guide mode: frames every ~2.5s -> spoken English guidance
/// (where to go, obstacle warning, what the thing is) in realtime.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  static const cream = Color(0xFFF7F4EC);
  static const ink = Color(0xFF1F2933);
  static const teal = Color(0xFF0B6B6B);
  static const pill = Color(0xFFDDE6E6);

  CameraController? _camera;
  bool _cameraReady = false;
  bool _flash = false;
  bool _busy = false;
  Uint8List? _photo;
  String _photoPath = '';
  String _result = 'Point the camera at anything, then Capture & Read.';
  final _picker = ImagePicker();

  // Live Guide state.
  bool _live = false;
  bool _guideBusy = false;
  Timer? _liveTimer;
  LiveGuideResult? _guide;
  String _lastSpokenGuide = '';
  DateTime _lastSpokenAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    _live = false;
    voiceService.stop();
    _camera?.dispose();
    super.dispose();
  }

  Future<void> _toggleLive() async {
    if (_live) {
      _stopLive();
      unawaited(say('Live Guide stopped.'));
      return;
    }
    if (_camera == null || !_cameraReady) {
      unawaited(
        say(
          'Live Guide needs the live camera. Allow camera permission, '
          'then tap Live Guide again.',
        ),
      );
      setState(
        () => _result =
            'Live Guide needs the live camera. Allow camera '
            'permission in Settings, then tap Live Guide again.',
      );
      return;
    }
    setState(() {
      _live = true;
      _photo = null; // Show the live preview, not a still photo.
      _guide = null;
      _result = 'Live Guide on. Walk slowly.';
    });
    await say(
      'Live Guide on. I will speak where to go and warn about '
      'obstacles. This helps you, it does not replace your cane. '
      'Walk slowly.',
    );
    if (!mounted || !_live) return;
    _liveTimer = Timer.periodic(
      const Duration(milliseconds: 2500),
      (_) => _guideTick(),
    );
    unawaited(_guideTick());
  }

  void _stopLive() {
    _liveTimer?.cancel();
    _liveTimer = null;
    if (mounted) setState(() => _live = false);
  }

  /// One throttled Live Guide frame. Skips while the previous frame
  /// is still being read, so frames never pile up.
  Future<void> _guideTick() async {
    if (!_live || _guideBusy || _busy) return;
    final cam = _camera;
    if (cam == null || !_cameraReady) return;
    _guideBusy = true;
    try {
      final file = await cam.takePicture();
      final bytes = await file.readAsBytes();
      var guide = await scanService.guideFrame(
        bytes,
        language: settings.language,
      );
      if (guide == null) {
        // Offline / no key: ML Kit OCR text is the fallback voice.
        final ocr = await scanService.ocrText(file.path);
        guide = LiveGuideResult(
          direction: 'unclear',
          obstacle: '',
          thing: '',
          distance: '',
          speak: ocr.isNotEmpty
              ? 'Text ahead: $ocr'
              : apiKeys.has(ApiKeyKind.gemini)
              ? 'I cannot see clearly right now. Walk slowly.'
              : 'Save your Gemini API key on Home for Live Guide. '
                    'Without it I can only read clear printed text.',
        );
      }
      if (!mounted || !_live) return;
      setState(() {
        _guide = guide;
        _result = guide!.speak;
      });
      final now = DateTime.now();
      if (shouldSpeakGuide(
        previous: _lastSpokenGuide,
        next: guide,
        sinceLastSpoken: now.difference(_lastSpokenAt),
      )) {
        _lastSpokenGuide = guide.speak;
        _lastSpokenAt = now;
        await voiceService.speak(guide.speak, settings.language);
      }
    } catch (_) {
      // A dropped frame is fine; the next tick tries again.
    } finally {
      _guideBusy = false;
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraReady = true;
      });
    } catch (_) {
      // No camera / permission denied: Capture falls back to the
      // system camera app via image_picker.
      if (mounted) setState(() => _cameraReady = false);
    }
  }

  Future<void> _toggleFlash() async {
    final cam = _camera;
    if (cam == null || !_cameraReady) {
      unawaited(say('Flash needs the live camera. Allow camera permission.'));
      return;
    }
    try {
      await cam.setFlashMode(_flash ? FlashMode.off : FlashMode.torch);
      setState(() => _flash = !_flash);
    } catch (_) {
      unawaited(say('Flash is not available on this camera.'));
    }
  }

  Future<void> _capture({bool gallery = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _result = 'Reading...';
    });
    try {
      XFile? file;
      if (gallery) {
        file = await _picker.pickImage(source: ImageSource.gallery);
      } else if (_camera != null && _cameraReady) {
        file = await _camera!.takePicture();
      } else {
        file = await _picker.pickImage(source: ImageSource.camera);
      }
      if (file == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _result = 'No photo taken. Try Capture & Read again.';
          });
        }
        return;
      }
      final bytes = await file.readAsBytes();
      _photo = bytes;
      _photoPath = file.path;
      if (mounted) setState(() {});
      await _read(bytes, file.path);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _result =
              'Camera failed. Allow camera permission in Settings, '
              'or pick a photo from the gallery icon.';
        });
      }
      unawaited(
        say('Camera failed. Allow camera permission, or pick a photo.'),
      );
    }
  }

  Future<void> _read(Uint8List bytes, String path, {String? question}) async {
    var text = await scanService.readImage(
      bytes,
      question: question,
      language: settings.language,
    );
    if (text.isEmpty) {
      final ocr = await scanService.ocrText(path);
      text = ocr.isNotEmpty
          ? ocr
          : apiKeys.has(ApiKeyKind.gemini)
          ? 'I could not read this photo. Move closer, keep it steady, '
                'add light, and capture again.'
          : 'Save your Gemini API key on the Home page to read '
                'anything aloud. Without a key I can only read clear '
                'printed text on the phone.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = text;
    });
    await voiceService.speak(text, settings.language);
  }

  Future<void> _askFollowUp() async {
    final photo = _photo;
    if (photo == null) {
      unawaited(say('Capture a photo first, then ask me about it.'));
      return;
    }
    final stt = SpeechToText();
    var heard = '';
    try {
      if (!await stt.initialize(onError: (_) {}, onStatus: (_) {})) {
        unawaited(say('Microphone is off. Allow it in Settings.'));
        return;
      }
      unawaited(say('Ask your question.'));
      await Future<void>.delayed(const Duration(seconds: 2));
      final done = Completer<void>();
      await stt.listen(
        listenOptions: SpeechListenOptions(
          localeId: settings.language,
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (r) {
          heard = r.recognizedWords;
          if (r.finalResult && !done.isCompleted) done.complete();
        },
      );
      await done.future.timeout(
        const Duration(seconds: 18),
        onTimeout: () {},
      );
      await stt.stop();
    } catch (_) {}
    if (heard.trim().isEmpty) {
      unawaited(say('I did not catch the question. Ask again.'));
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _result = 'You asked: $heard\nThinking...';
    });
    await _read(photo, _photoPath, question: heard);
  }

  Widget _guideChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cornerFrame() {
    Widget corner(Alignment a, bool top, bool left) {
      return Align(
        alignment: a,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            border: Border(
              top: top
                  ? const BorderSide(color: teal, width: 7)
                  : BorderSide.none,
              bottom: !top
                  ? const BorderSide(color: teal, width: 7)
                  : BorderSide.none,
              left: left
                  ? const BorderSide(color: teal, width: 7)
                  : BorderSide.none,
              right: !left
                  ? const BorderSide(color: teal, width: 7)
                  : BorderSide.none,
            ),
            borderRadius: BorderRadius.only(
              topLeft: top && left ? const Radius.circular(18) : Radius.zero,
              topRight: top && !left ? const Radius.circular(18) : Radius.zero,
              bottomLeft: !top && left
                  ? const Radius.circular(18)
                  : Radius.zero,
              bottomRight: !top && !left
                  ? const Radius.circular(18)
                  : Radius.zero,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(44),
      child: Stack(
        children: [
          corner(Alignment.topLeft, true, true),
          corner(Alignment.topRight, true, false),
          corner(Alignment.bottomLeft, false, true),
          corner(Alignment.bottomRight, false, false),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 28,
                          color: ink,
                        ),
                        tooltip: 'Back',
                      ),
                      const Text(
                        'Scan Camera',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const Spacer(),
                      Semantics(
                        button: true,
                        label:
                            'Language ${settings.languageName}. Tap to change.',
                        child: InkWell(
                          onTap: () {
                            settings.cycleLanguage();
                            setState(() {});
                            voiceService.speak(
                              settings.languageGreeting,
                              settings.language,
                            );
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: pill,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              settings.languageLabel,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4B5563),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      height: 430,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8E2D6),
                        border: Border.all(color: const Color(0xFF9AA5A5)),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (photo != null)
                            Image.memory(photo, fit: BoxFit.cover)
                          else if (_cameraReady && _camera != null)
                            CameraPreview(_camera!)
                          else
                            const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.medication_outlined,
                                  size: 92,
                                  color: Color(0xFF5B6B7F),
                                ),
                                SizedBox(height: 14),
                                Text(
                                  'MEDICINE',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 3,
                                    color: Color(0xFF374151),
                                  ),
                                ),
                                SizedBox(height: 8),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 36,
                                  ),
                                  child: Text(
                                    'Scan anything: medicine, notice, '
                                    'bill, signboard, book, currency, '
                                    'QR, label or surroundings.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Color(0xFF5B6B7F),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          _cornerFrame(),
                          Positioned(
                            top: 16,
                            right: 16,
                            child: Semantics(
                              button: true,
                              label: 'Flashlight',
                              child: Material(
                                color: Colors.white.withValues(alpha: 0.85),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: _toggleFlash,
                                  customBorder: const CircleBorder(),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Icon(
                                      _flash
                                          ? Icons.flashlight_on
                                          : Icons.flashlight_off_outlined,
                                      size: 30,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 16,
                            child: Semantics(
                              button: true,
                              label: 'Pick photo from gallery',
                              child: Material(
                                color: Colors.white.withValues(alpha: 0.85),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: () => _capture(gallery: true),
                                  customBorder: const CircleBorder(),
                                  child: const Padding(
                                    padding: EdgeInsets.all(14),
                                    child: Icon(
                                      Icons.photo_library_outlined,
                                      size: 28,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Read Aloud',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 150),
                          child: SingleChildScrollView(
                            child: Text(
                              _result,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.4,
                                color: ink,
                              ),
                            ),
                          ),
                        ),
                        if (_live && _guide != null) ...[
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _guideChip(
                                _guide!.direction == 'stop'
                                    ? Icons.pan_tool_outlined
                                    : _guide!.direction == 'left'
                                    ? Icons.turn_left
                                    : _guide!.direction == 'right'
                                    ? Icons.turn_right
                                    : Icons.straight,
                                _guide!.direction.toUpperCase(),
                                _guide!.urgent ? const Color(0xFFB3261E) : teal,
                              ),
                              if (_guide!.obstacle.isNotEmpty)
                                _guideChip(
                                  Icons.warning_amber_outlined,
                                  _guide!.obstacle,
                                  const Color(0xFFB3261E),
                                ),
                              if (_guide!.thing.isNotEmpty)
                                _guideChip(
                                  Icons.visibility_outlined,
                                  _guide!.thing,
                                  ink,
                                ),
                              if (_guide!.distance.isNotEmpty)
                                _guideChip(
                                  Icons.straighten_outlined,
                                  _guide!.distance,
                                  ink,
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Semantics(
                              button: true,
                              label: 'Read aloud again',
                              child: InkWell(
                                onTap: () => voiceService.speak(
                                  _result,
                                  settings.language,
                                ),
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: const BoxDecoration(
                                    color: teal,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.volume_up_outlined,
                                    size: 36,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Material(
                              color: pill,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                onTap: () {
                                  _stopLive();
                                  voiceService.stop();
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 30,
                                    vertical: 16,
                                  ),
                                  child: Text(
                                    'Stop',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _busy ? null : _askFollowUp,
                              icon: const Icon(Icons.mic, color: teal),
                              label: const Text(
                                'Ask',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: teal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 76,
                    child: FilledButton(
                      onPressed: _toggleLive,
                      style: FilledButton.styleFrom(
                        backgroundColor: _live ? const Color(0xFFB3261E) : ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _live
                                ? Icons.stop_circle_outlined
                                : Icons.videocam_outlined,
                            size: 30,
                          ),
                          const SizedBox(width: 14),
                          Text(_live ? 'Stop Live Guide' : 'Live Guide'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Live Guide speaks where to go and warns about '
                    'obstacles. It helps you — it does not replace '
                    'your cane. Walk slowly.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF5B6B7F),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 76,
                    child: FilledButton(
                      onPressed: _busy ? null : _capture,
                      style: FilledButton.styleFrom(
                        backgroundColor: teal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_busy ? 'Reading...' : 'Capture & Read'),
                          const SizedBox(width: 14),
                          const Icon(Icons.camera_alt_outlined, size: 30),
                        ],
                      ),
                    ),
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
