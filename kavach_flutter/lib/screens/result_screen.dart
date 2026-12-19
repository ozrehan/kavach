// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable for all targets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kavach_client/kavach_client.dart';

import '../services/settings.dart';
import '../services/voice_service.dart';
import '../widgets/common.dart';

/// Big verdict screen. Result is spoken automatically — no result is
/// ever shown without being spoken (blind mode rule).
class ResultScreen extends StatefulWidget {
  final RakshaResult result;
  final String mode;
  final String language;

  const ResultScreen({
    super.key,
    required this.result,
    required this.mode,
    required this.language,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.result.verdict == 'FRAUD' || widget.result.verdict == 'SOS') {
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 250));
        await HapticFeedback.heavyImpact();
      } else if (widget.result.verdict == 'RISKY') {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
      await voiceService.speak(widget.result.spokenText, widget.language);
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final easy = widget.mode == 'easy';
    final color = switch (r.verdict) {
      'FRAUD' || 'SOS' => KavachColors.danger,
      'RISKY' => KavachColors.amber,
      _ => KavachColors.safe,
    };
    final icon = switch (r.verdict) {
      'SOS' => Icons.sos,
      'FRAUD' => Icons.dangerous,
      'RISKY' => Icons.warning_amber,
      _ => Icons.check_circle,
    };

    return Scaffold(
      backgroundColor: easy ? KavachColors.cream : KavachColors.bg,
      appBar: AppBar(
        title: const Text(
          'Kavach Result',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: KavachColors.navy,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: KavachColors.primaryGradient,
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
      ),
      bottomNavigationBar: const EasyBar(
        helpText:
            'Yeh result hai. Phir se suno button se dobara suno. Home button se wapas jao.',
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: 'Result ${r.verdict}. ${r.spokenText}',
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  decoration: BoxDecoration(
                    gradient: KavachColors.gradientFor(color),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: KavachColors.softShadow(color),
                  ),
                  child: Column(
                    children: [
                      Icon(icon, size: 72, color: Colors.white),
                      const SizedBox(height: 8),
                      Text(
                        r.verdict,
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    r.easyLines,
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: (easy ? 28 : 24) * settings.fontScale,
                      height: easy ? 1.8 : 1.5,
                      letterSpacing: easy ? 1.2 : 0.4,
                    ),
                  ),
                ),
              ),
              if (r.reasons.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: KavachColors.mint),
                  ),
                  child: Text(
                    'Why (${r.confidence}% sure): ${r.reasons}',
                    style: const TextStyle(
                      fontSize: 16,
                      color: KavachColors.ink,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Phir se suno, replay',
                      child: FilledButton.icon(
                        onPressed: () =>
                            voiceService.speak(r.spokenText, widget.language),
                        icon: const Icon(Icons.replay),
                        label: const Text(
                          'Phir se suno',
                          style: TextStyle(fontSize: 20),
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await voiceService.stop();
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.home),
                      label: const Text(
                        'Home',
                        style: TextStyle(fontSize: 20),
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
