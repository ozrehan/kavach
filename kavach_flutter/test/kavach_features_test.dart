import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/services/command_parser.dart';
import 'package:kavach/services/readers.dart';
import 'package:kavach/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('voice command parser (Hindi/Telugu/English)', () {
    final cases = <String, KavachCommand>{
      'SOS madad karo': KavachCommand.sos,
      'emergency help me': KavachCommand.sos,
      'sahayam kavali': KavachCommand.sos,
      'call family': KavachCommand.callFamily,
      'family ko call karo': KavachCommand.callFamily,
      'dawai scan karo': KavachCommand.scanMedicine,
      'scan medicine': KavachCommand.scanMedicine,
      'QR scan karo': KavachCommand.scanQr,
      'amount kitna hai': KavachCommand.scanQr,
      'note kitna hai': KavachCommand.readCurrency,
      'dabbu entha': KavachCommand.readCurrency,
      'board padho': KavachCommand.readSignboard,
      'bus number batao': KavachCommand.readSignboard,
      'scam check karo': KavachCommand.checkScam,
      'phir se bolo': KavachCommand.repeat,
      'malli cheppu': KavachCommand.repeat,
      'dheere bolo': KavachCommand.slower,
      'tez bolo': KavachCommand.faster,
      'bada text karo': KavachCommand.biggerText,
      'chhota text karo': KavachCommand.smallerText,
      'hindi mein bolo': KavachCommand.langHindi,
      'telugu mein bolo': KavachCommand.langTelugu,
      'english please': KavachCommand.langEnglish,
      'settings kholo': KavachCommand.openSettings,
      'history dikhao': KavachCommand.openHistory,
      'family kholo': KavachCommand.openFamily,
      'medicine page': KavachCommand.openMedicine,
      'easy read kholo': KavachCommand.openEasyRead,
      'scan kholo': KavachCommand.openScan,
      'voice kholo': KavachCommand.openVoice,
      'ghar jao': KavachCommand.openHome,
      'wapas jao': KavachCommand.goBack,
      'aaj mausam kaisa hai': KavachCommand.unknown,
    };
    cases.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(parseCommand(input).command, expected);
      });
    });
    test('every example chip parses to a real command', () {
      for (final e in commandExamples) {
        expect(
          parseCommand(e).command,
          isNot(KavachCommand.unknown),
          reason: e,
        );
      }
    });
  });

  group('UPI QR reader', () {
    test('amount + shop name spoken', () {
      final info = parseUpiQr(
        'upi://pay?pa=shop@okhdfc&pn=Sharma%20Store&am=500',
      );
      expect(info.isUpi, isTrue);
      expect(info.amount, '500');
      expect(info.receiverName, 'Sharma Store');
      expect(info.spoken('hi-IN'), contains('500'));
      expect(info.spoken('hi-IN'), contains('Sharma Store'));
    });
    test('missing amount = collect-request warning', () {
      final info = parseUpiQr('upi://pay?pa=shop@okhdfc&pn=Shop');
      expect(info.amountMissing, isTrue);
      expect(info.spoken('en-IN'), contains('Warning'));
      expect(info.easyLines, contains('NOT WRITTEN'));
    });
    test('personal mobile receiver warning', () {
      final info = parseUpiQr('upi://pay?pa=9876543210@paytm&am=200');
      expect(info.receiverLooksPersonal, isTrue);
      expect(info.spoken('hi-IN'), contains('personal'));
    });
    test('non-UPI QR rejected', () {
      final info = parseUpiQr('https://example.com/pay');
      expect(info.isUpi, isFalse);
      expect(info.spoken('en-IN'), contains('not a UPI'));
    });
  });

  group('currency reader (OCR-based)', () {
    test('denominations detected largest-first', () {
      expect(detectDenomination('RESERVE BANK OF INDIA 500 RUPEES'), 500);
      expect(detectDenomination('200 rupees'), 200);
      expect(detectDenomination('100'), 100);
      expect(detectDenomination('fifty rupees'), 50);
      expect(detectDenomination('paanch sau rupaye'), 500);
    });
    test('uncertain OCR returns null + honest spoken fallback', () {
      expect(detectDenomination('hello world'), isNull);
      expect(denominationSpoken(null, 'hi-IN'), contains('Pakka nahi'));
      expect(denominationSpoken(500, 'te-IN'), contains('500'));
    });
  });

  group('signboard reader', () {
    test('numbers first, max 4 lines', () {
      final s = signboardSummary(
        'Welcome to Hyderabad\nBus 47K\nMiyapur Depot\n'
        'Platform 3\nExtra line here',
      );
      final lines = s.split('\n');
      expect(lines.length, lessThanOrEqualTo(4));
      expect(lines.first, contains(RegExp(r'\d')));
    });
    test('empty OCR stays empty (fail-soft)', () {
      expect(signboardSummary('  \n '), '');
    });
  });

  group('settings persistence', () {
    test('update saves and load restores', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AppSettings();
      s.update(() {
        s.language = 'te-IN';
        s.mode = 'easy';
        s.fontScale = 1.4;
        s.highContrast = true;
        s.familyPhone = '9999999999';
      });
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final restored = AppSettings();
      await restored.load();
      expect(restored.language, 'te-IN');
      expect(restored.mode, 'easy');
      expect(restored.fontScale, 1.4);
      expect(restored.highContrast, isTrue);
      expect(restored.familyPhone, '9999999999');
    });
  });
}
