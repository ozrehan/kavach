import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/screens/dyslexia_page.dart';
import 'package:kavach/services/scan_service.dart';
import 'package:kavach/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('language selector', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      settings.language = 'en-IN';
    });

    test('cycles EN -> HI -> TE -> EN with labels and greetings', () {
      expect(settings.languageLabel, 'EN');
      expect(settings.cycleLanguage(), 'hi-IN');
      expect(settings.languageLabel, 'HI');
      expect(settings.languageName, 'Hindi');
      expect(settings.languageGreeting, contains('हिंदी'));
      expect(settings.cycleLanguage(), 'te-IN');
      expect(settings.languageLabel, 'TE');
      expect(settings.languageGreeting, contains('తెలుగు'));
      expect(settings.cycleLanguage(), 'en-IN');
    });

    test('setLanguage ignores unknown locales', () {
      settings.setLanguage('fr-FR');
      expect(settings.language, 'en-IN');
      settings.setLanguage('te-IN');
      expect(settings.language, 'te-IN');
    });

    test('scan and live prompts follow selected language', () {
      expect(ScanService.scanPromptFor('hi-IN'), contains('Hindi'));
      expect(ScanService.scanPromptFor('te-IN'), contains('Telugu'));
      expect(ScanService.liveGuidePromptFor('hi-IN'), contains('Hindi'));
      expect(ScanService.liveGuidePromptFor('en-IN'), contains('English'));
    });
  });

  group('dyslexia easy reader helpers', () {
    test('short lines of six words', () {
      final lines = easyReadLines(
        'one two three four five six seven eight nine',
      );
      expect(lines, ['one two three four five six', 'seven eight nine']);
    });

    test('empty text gives no lines', () {
      expect(easyReadLines('   '), isEmpty);
    });

    test('spelling help spaces letters', () {
      expect(spellWord('medicine,'), 'm e d i c i n e');
    });
  });
}
