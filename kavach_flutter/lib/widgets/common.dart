import 'package:flutter/foundation.dart';
// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../client.dart';
import '../services/api_keys.dart';
import '../services/file_bytes.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';

/// Kavach design system: deep navy + teal, huge touch targets.
class KavachColors {
  static const navy = Color(0xFF0A1E3C);
  static const navy2 = Color(0xFF14365F);
  static const teal = Color(0xFF0B8F8C);
  static const tealBright = Color(0xFF14B8A6);
  static const mint = Color(0xFFD9F2EC);
  static const cream = Color(0xFFFFF8E7);
  static const bg = Color(0xFFF2F6F4);
  static const ink = Color(0xFF10233F);
  static const muted = Color(0xFF5B6B7F);
  static const danger = Color(0xFFDC2626);
  static const safe = Color(0xFF15803D);
  static const primaryGradient = LinearGradient(
    colors: [navy2, teal],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient gradientFor(Color base) {
    final hsl = HSLColor.fromColor(base);
    final dark = hsl
        .withLightness((hsl.lightness - 0.13).clamp(0.0, 1.0))
        .toColor();
    final light = hsl
        .withLightness((hsl.lightness + 0.10).clamp(0.0, 1.0))
        .toColor();
    return LinearGradient(
      colors: [dark, base, light],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static List<BoxShadow> softShadow([Color c = navy]) => [
    BoxShadow(
      color: c.withValues(alpha: 0.18),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}

Future<void> haptic([bool heavy = false]) async {
  if (!settings.haptics) return;
  if (heavy) {
    await HapticFeedback.heavyImpact();
  } else {
    await HapticFeedback.mediumImpact();
  }
}

/// Standard page: gradient title bar, body, Repeat/Help bar.
class PageScaffold extends StatelessWidget {
  final String title;
  final String helpText;
  final Widget body;
  const PageScaffold({
    super.key,
    required this.title,
    required this.helpText,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Scaffold(
        backgroundColor: settings.highContrast ? Colors.black : KavachColors.bg,
        appBar: AppBar(
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          backgroundColor: settings.highContrast
              ? Colors.black
              : KavachColors.navy,
          foregroundColor: settings.highContrast ? Colors.yellow : Colors.white,
          flexibleSpace: settings.highContrast
              ? null
              : Container(
                  decoration: const BoxDecoration(
                    gradient: KavachColors.primaryGradient,
                  ),
                ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.replay),
              tooltip: 'Repeat last spoken',
              onPressed: voiceService.repeatLast,
            ),
            IconButton(
              icon: const Icon(Icons.help_outline),
              tooltip: 'Help',
              onPressed: () => say(helpText),
            ),
          ],
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}

/// One big button with icon + label + sub-label.
class BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color? color;
  final VoidCallback? onTap;
  const BigButton({
    super.key,
    required this.icon,
    required this.label,
    this.sub = '',
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final base = color ?? KavachColors.navy2;
    return Semantics(
      button: true,
      label: sub.isEmpty ? label : '$label. $sub',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Ink(
            decoration: BoxDecoration(
              gradient: KavachColors.gradientFor(base),
              borderRadius: BorderRadius.circular(26),
              boxShadow: KavachColors.softShadow(base),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(icon, size: 34, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Talk button: tap, speak the task (English by default), tap again.
/// On-device speech recognition first; recorded clip + Gnani
/// transcribe only as fallback. Typing always stays available.
class MicButton extends StatefulWidget {
  final void Function(String transcript) onTranscript;
  final double size;
  const MicButton({super.key, required this.onTranscript, this.size = 150});
  @override
  State<MicButton> createState() => MicButtonState();
}

class MicButtonState extends State<MicButton> {
  /// Start listening programmatically (conversation loop).
  Future<void> startListening() async {
    if (!_recording && !_busy) await _toggle();
  }

  final AudioRecorder _recorder = AudioRecorder();
  final SpeechToText _stt = SpeechToText();
  bool _recording = false;
  bool _busy = false;
  String _heard = '';

  Future<void> _toggle() async {
    if (_recording) {
      if (_stt.isListening) {
        await _stt.stop();
        setState(() {
          _recording = false;
          _busy = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (mounted) setState(() => _busy = false);
        if (_heard.trim().isNotEmpty) {
          widget.onTranscript(_heard.trim());
        } else {
          await say('I did not catch that. Speak again, or type it.');
        }
        return;
      }
      await _toggleRecord();
      return;
    }
    await voiceService.stop();
    var available = false;
    try {
      available = await _stt.initialize(onError: (_) {}, onStatus: (_) {});
    } catch (_) {
      available = false;
    }
    if (!available) {
      await _toggleRecord();
      return;
    }
    _heard = '';
    await haptic();
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        partialResults: true,
        localeId: settings.language,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 4),
      ),
      onResult: (r) {
        _heard = r.recognizedWords;
        if (r.finalResult && _heard.trim().isNotEmpty) {
          if (mounted) setState(() => _recording = false);
          widget.onTranscript(_heard.trim());
        }
      },
    );
    if (_stt.isListening) {
      if (mounted) setState(() => _recording = true);
    } else {
      await _toggleRecord();
    }
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _busy = true;
      });
      try {
        if (path == null) {
          await say('Recording failed. Speak again.');
          return;
        }
        final bytes = await readFileBytes(path);
        if (bytes.isEmpty) {
          await say('No audio heard. Type the task instead.');
          return;
        }
        final transcript = await client.agent
            .transcribe(
              ByteData.sublistView(bytes),
              settings.language,
              appGnaniApiKey: apiKeys.orNull(ApiKeyKind.gnani),
            )
            .timeout(const Duration(seconds: 20));
        if (transcript.trim().isEmpty) {
          await say('I did not catch that. Check the Gnani key, or type it.');
          return;
        }
        widget.onTranscript(transcript);
      } catch (_) {
        await say('Voice failed. Type the task instead.');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (!await _recorder.hasPermission()) {
      await say(
        'Microphone permission is off. Allow it in phone Settings, '
        'or type the task.',
      );
      return;
    }
    await voiceService.stop();
    var path = 'kavach_clip.wav';
    if (!kIsWeb) {
      final dir = await getTemporaryDirectory();
      path = '${dir.path}/kavach_clip.wav';
    }
    await haptic();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.wav),
      path: path,
    );
    if (mounted) setState(() => _recording = true);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _recording ? 'Stop recording' : 'Talk: speak your task',
      child: InkWell(
        onTap: _busy && !_recording ? null : _toggle,
        customBorder: const CircleBorder(),
        child: Container(
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: _recording
                ? const LinearGradient(
                    colors: [Color(0xFF991B1B), KavachColors.danger],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : const LinearGradient(
                    colors: [KavachColors.navy, KavachColors.tealBright],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.7),
              width: 4,
            ),
            boxShadow: [
              BoxShadow(
                color: (_recording ? KavachColors.danger : KavachColors.teal)
                    .withValues(alpha: 0.45),
                blurRadius: 34,
                spreadRadius: 6,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _recording ? Icons.stop : Icons.mic,
                size: widget.size * 0.42,
                color: Colors.white,
              ),
              if (widget.size >= 90)
                Text(
                  _busy
                      ? '...'
                      : _recording
                      ? 'STOP'
                      : 'TALK',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
