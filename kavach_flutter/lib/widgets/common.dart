import 'package:flutter/foundation.dart';
// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable for all targets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';

import '../client.dart';
import '../screens/result_screen.dart';
import '../services/file_bytes.dart';
import '../services/location_service.dart';
import '../services/ocr_service.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';

/// Kavach design system: deep navy + teal + cream, premium and calm,
/// built for huge touch targets and high contrast.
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
  static const amber = Color(0xFFD97706);
  static const danger = Color(0xFFDC2626);
  static const safe = Color(0xFF15803D);
  static const primaryGradient = LinearGradient(
    colors: [navy2, teal],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const heroGradient = LinearGradient(
    colors: [Color(0x000A1E3C), Color(0xCC0A1E3C)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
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

/// Every page gets the same easy options: Back, Home, Repeat, Help.
/// Large touch targets, text labels (no emoji), semantics for TalkBack.
class EasyBar extends StatelessWidget {
  final String helpText;
  const EasyBar({super.key, required this.helpText});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String label, VoidCallback onTap) {
      return Expanded(
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 28,
                    color: settings.highContrast
                        ? Colors.yellow
                        : KavachColors.teal,
                  ),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: settings.highContrast
                          ? Colors.yellow
                          : KavachColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        decoration: BoxDecoration(
          color: settings.highContrast ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: settings.highContrast ? Colors.yellow : KavachColors.mint,
          ),
          boxShadow: KavachColors.softShadow(),
        ),
        child: Row(
          children: [
            btn(Icons.arrow_back, 'Back', () {
              if (Navigator.canPop(context)) Navigator.pop(context);
            }),
            btn(Icons.home, 'Home', () {
              Navigator.popUntil(context, (r) => r.isFirst);
            }),
            btn(Icons.replay, 'Repeat', voiceService.repeatLast),
            btn(Icons.help_outline, 'Help', () => say(helpText)),
          ],
        ),
      ),
    );
  }
}

/// Standard page: title, body, EasyBar at bottom. Background follows
/// Easy Read cream / high-contrast settings.
class PageScaffold extends StatelessWidget {
  final String title;
  final String helpText;
  final Widget body;
  final bool creamBackground;
  const PageScaffold({
    super.key,
    required this.title,
    required this.helpText,
    required this.body,
    this.creamBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: settings.highContrast
              ? Colors.black
              : (creamBackground || settings.mode == 'easy')
              ? KavachColors.cream
              : KavachColors.bg,
          appBar: AppBar(
            title: Text(
              title,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
            backgroundColor: settings.highContrast
                ? Colors.black
                : KavachColors.navy,
            foregroundColor: settings.highContrast
                ? Colors.yellow
                : Colors.white,
            flexibleSpace: settings.highContrast
                ? null
                : Container(
                    decoration: const BoxDecoration(
                      gradient: KavachColors.primaryGradient,
                    ),
                  ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
          ),
          body: SafeArea(child: body),
          bottomNavigationBar: EasyBar(helpText: helpText),
        );
      },
    );
  }
}

/// One big easy button with icon + label + sub-label.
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
                  style: TextStyle(
                    fontSize: 19 * settings.fontScale,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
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

/// Generated image with graceful fallback (icon) if asset is missing.
class KavachImage extends StatelessWidget {
  final String asset;
  final double height;
  const KavachImage({super.key, required this.asset, this.height = 170});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Image.asset(
        asset,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: 'Kavach illustration',
        errorBuilder: (_, _, _) => Container(
          height: height,
          color: KavachColors.mint,
          child: const Icon(Icons.shield, size: 80, color: KavachColors.teal),
        ),
      ),
    );
  }
}

/// Run scam/text check on server, then show spoken Result page.
/// Location is attached only if permission was already granted.
Future<void> runCheck(
  BuildContext context,
  String text,
  String inputType,
) async {
  final clean = text.trim();
  if (clean.isEmpty) {
    await say('Kuch mila nahi. Phir se try karo.');
    return;
  }
  try {
    final location = await locationService.currentLocationText();
    final result = await client.raksha.checkText(
      clean,
      settings.mode,
      settings.language,
      inputType,
      location,
    );
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          result: result,
          mode: settings.mode,
          language: settings.language,
        ),
      ),
    );
  } catch (e) {
    await say('Server se connect nahi hua. Server chal raha hai kya?');
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}

/// Camera/gallery -> OCR text. Returns '' with spoken reason on failure.
Future<String> pickAndOcr(BuildContext context, ImageSource source) async {
  if (kIsWeb && source == ImageSource.camera) {
    await say('Camera scan phone par chalega. Yahan type karo ya bolo.');
    return '';
  }
  try {
    final img = await ImagePicker().pickImage(source: source);
    if (img == null) return '';
    final text = await recognizeTextFromImage(img.path);
    if (text.trim().isEmpty) {
      await say(
        kIsWeb
            ? 'Web par photo padhna nahi hota. Phone par scan karo, ya type karo.'
            : 'Photo mein text nahi mila. Paas se phir photo lo.',
      );
      return '';
    }
    return text;
  } catch (_) {
    await say('Scan fail hua. Type karke try karo.');
    return '';
  }
}

/// SOS action shared by SOS page, voice command and shake trigger.
Future<void> sendSos(BuildContext context) async {
  await haptic(true);
  try {
    final location = await locationService.currentLocationText();
    final result = await client.raksha.sos(
      settings.mode,
      settings.language,
      location,
    );
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          result: result,
          mode: settings.mode,
          language: settings.language,
        ),
      ),
    );
  } catch (_) {
    // Even if server is down, speak + vibrate so user knows to call.
    await haptic(true);
    await say(
      'SOS server tak nahi gaya. Family ko call karo. '
      'Call family button dabao.',
    );
  }
}

/// Call family via tel: intent. Uses saved number, else opens dialer.
Future<void> callFamily() async {
  final number = settings.familyPhone.trim();
  final uri = Uri.parse(number.isEmpty ? 'tel:' : 'tel:$number');
  try {
    final ok = await launchUrl(uri);
    if (!ok) await say('Call nahi khula. Phone app se call karo.');
  } catch (_) {
    await say('Call nahi khula. Phone app se call karo.');
  }
}

/// Giant mic button: tap to record, tap again to stop -> transcript
/// callback. Typed fallback always stays available on the page.
class MicButton extends StatefulWidget {
  final void Function(String transcript) onTranscript;
  final double size;
  const MicButton({super.key, required this.onTranscript, this.size = 170});

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  bool _busy = false;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _busy = true;
      });
      try {
        if (path == null) {
          await say('Recording nahi hui. Phir bolo.');
          return;
        }
        final bytes = await readFileBytes(path);
        if (bytes.isEmpty) {
          await say('Awaaz nahi mili. Type karke try karo.');
          return;
        }
        final transcript = await client.raksha.transcribe(
          ByteData.sublistView(bytes),
          settings.language,
        );
        if (transcript.trim().isEmpty) {
          await say('Samajh nahi aaya. Gnani key check karo, ya type karo.');
          return;
        }
        widget.onTranscript(transcript);
      } catch (_) {
        await say('Voice fail hua. Type karke try karo.');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (!await _recorder.hasPermission()) {
      await say('Mic permission do, tabhi main sun paunga.');
      return;
    }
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
    setState(() => _recording = true);
    await say('Boliye, main sun raha hoon. Khatam ho to phir mic dabao.');
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _recording ? 'Recording band karo' : 'Boliye, main sun raha hoon',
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
              Text(
                _busy
                    ? '...'
                    : _recording
                    ? 'STOP'
                    : 'BOLO',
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
