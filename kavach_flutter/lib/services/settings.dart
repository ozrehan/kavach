import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide easy settings, persisted on device. Every page reads these
/// so language / font / contrast / voice speed apply everywhere.
class AppSettings extends ChangeNotifier {
  String language = 'hi-IN'; // hi-IN | te-IN | en-IN
  String mode = 'blind'; // blind | easy | elder
  double voiceSpeed = 0.45;
  double fontScale = 1.0;
  double lineSpacing = 1.6;
  bool highContrast = false;
  bool haptics = true;
  bool shakeSos = true;
  bool shareLocation = true;
  String familyPhone = '';
  String lastSpoken = '';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      language = p.getString('language') ?? language;
      mode = p.getString('mode') ?? mode;
      voiceSpeed = p.getDouble('voiceSpeed') ?? voiceSpeed;
      fontScale = p.getDouble('fontScale') ?? fontScale;
      lineSpacing = p.getDouble('lineSpacing') ?? lineSpacing;
      highContrast = p.getBool('highContrast') ?? highContrast;
      haptics = p.getBool('haptics') ?? haptics;
      shakeSos = p.getBool('shakeSos') ?? shakeSos;
      shareLocation = p.getBool('shareLocation') ?? shareLocation;
      familyPhone = p.getString('familyPhone') ?? '';
      notifyListeners();
    } catch (_) {
      // Defaults are fine; never block startup on settings.
    }
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('language', language);
      await p.setString('mode', mode);
      await p.setDouble('voiceSpeed', voiceSpeed);
      await p.setDouble('fontScale', fontScale);
      await p.setDouble('lineSpacing', lineSpacing);
      await p.setBool('highContrast', highContrast);
      await p.setBool('haptics', haptics);
      await p.setBool('shakeSos', shakeSos);
      await p.setBool('shareLocation', shareLocation);
      await p.setString('familyPhone', familyPhone);
    } catch (_) {}
  }

  void update(void Function() change) {
    change();
    notifyListeners();
    _save();
  }
}

final settings = AppSettings();
