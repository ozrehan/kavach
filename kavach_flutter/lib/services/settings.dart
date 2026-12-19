import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Agent app settings, persisted on device. English voice by default.
class AppSettings extends ChangeNotifier {
  String language = 'en-IN'; // en-IN | hi-IN | te-IN
  double voiceSpeed = 0.45;
  double fontScale = 1.0;
  bool highContrast = false;
  bool haptics = true;
  String cursorSpeed = 'normal'; // slow | normal | fast
  bool cursorEnabled = true;
  String lastSpoken = '';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getString('language');
      if (saved != null && ['en-IN', 'hi-IN', 'te-IN'].contains(saved)) {
        language = saved;
      }
      voiceSpeed = p.getDouble('voiceSpeed') ?? voiceSpeed;
      fontScale = p.getDouble('fontScale') ?? fontScale;
      highContrast = p.getBool('highContrast') ?? highContrast;
      haptics = p.getBool('haptics') ?? haptics;
      cursorSpeed = p.getString('cursorSpeed') ?? cursorSpeed;
      cursorEnabled = p.getBool('cursorEnabled') ?? cursorEnabled;
      notifyListeners();
    } catch (_) {
      // Defaults are fine; never block startup on settings.
    }
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('language', language);
      await p.setDouble('voiceSpeed', voiceSpeed);
      await p.setDouble('fontScale', fontScale);
      await p.setBool('highContrast', highContrast);
      await p.setBool('haptics', haptics);
      await p.setString('cursorSpeed', cursorSpeed);
      await p.setBool('cursorEnabled', cursorEnabled);
    } catch (_) {}
  }

  /// Short pill label: EN / HI / TE.
  String get languageLabel => switch (language) {
    'hi-IN' => 'HI',
    'te-IN' => 'TE',
    _ => 'EN',
  };

  String get languageName => switch (language) {
    'hi-IN' => 'Hindi',
    'te-IN' => 'Telugu',
    _ => 'English',
  };

  /// Spoken confirmation in the language itself, so the user hears
  /// the new voice working immediately.
  String get languageGreeting => switch (language) {
    'hi-IN' => 'हिंदी आवाज़ चालू है। अब मैं हिंदी में बोलूंगा।',
    'te-IN' => 'తెలుగు వాయిస్ ఆన్ అయింది. ఇప్పుడు నేను తెలుగులో మాట్లాడతాను.',
    _ => 'English voice on. I will speak in English now.',
  };

  /// EN -> HI -> TE -> EN. Returns the new locale; persisted.
  String cycleLanguage() {
    final next = switch (language) {
      'en-IN' => 'hi-IN',
      'hi-IN' => 'te-IN',
      _ => 'en-IN',
    };
    update(() => language = next);
    return next;
  }

  void setLanguage(String locale) {
    if (!['en-IN', 'hi-IN', 'te-IN'].contains(locale)) return;
    update(() => language = locale);
  }

  void update(void Function() change) {
    change();
    notifyListeners();
    _save();
  }
}

final settings = AppSettings();
