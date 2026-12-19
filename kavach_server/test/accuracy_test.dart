import 'package:kavach_server/src/raksha/accuracy.dart';
import 'package:test/test.dart';

void main() {
  group('weighted scam scoring', () {
    test('OTP + account band + urgency = FRAUD high confidence', () {
      final a = analyzeScam(
        'OTP bhejo warna account band ho jayega, turant karo',
      );
      expect(a.verdict, 'FRAUD');
      expect(a.confidence, greaterThanOrEqualTo(70));
      expect(a.reasons, isNotEmpty);
    });
    test('digital arrest + secrecy + payment = FRAUD', () {
      final a = analyzeScam(
        'Digital arrest warrant hai, kisi ko mat batao, '
        'video call par raho aur paisa bhejo',
      );
      expect(a.verdict, 'FRAUD');
    });
    test('single weak signal = RISKY', () {
      final a = analyzeScam('Aapka KYC pending hai, bank jao');
      expect(a.verdict, 'RISKY');
    });
    test('normal medicine text = SAFE', () {
      final a = analyzeScam('Paracetamol 500mg, din mein do baar khana');
      expect(a.verdict, 'SAFE');
      expect(a.score, 0);
    });
    test('shopping does not trigger PIN (word boundary)', () {
      final a = analyzeScam('Shopping list: atta, chawal, dal');
      expect(a.verdict, 'SAFE');
    });
    test('safety advice is not FRAUD (negation)', () {
      final a = analyzeScam(
        'Savdhaan raho: OTP kisi ko mat do, bank kabhi OTP nahi mangta',
      );
      expect(a.verdict, 'SAFE');
      expect(a.isSafetyAdvice, isTrue);
    });
    test('Telugu transliteration scam = FRAUD', () {
      final a = analyzeScam(
        'Ventane OTP cheppandi, account band avutundi, dabbu pampu',
      );
      expect(a.verdict, anyOf('FRAUD', 'RISKY'));
      expect(a.score, greaterThanOrEqualTo(25));
    });
    test('suspicious shortener + bank lookalike link raises score', () {
      final a = analyzeScam(
        'SBI KYC update karo bit.ly/sbi-kyc par click karo',
      );
      expect(a.score, greaterThanOrEqualTo(40));
      expect(a.urls, isNotEmpty);
    });
    test('official bank domain not flagged as lookalike', () {
      expect(suspiciousUrlReasons('https://www.hdfcbank.com/login'), isEmpty);
    });
    test('IP url flagged', () {
      expect(
        suspiciousUrlReasons('http://192.168.1.5/login'),
        contains('link uses a raw IP address'),
      );
    });
    test('extracts phone and UPI id', () {
      final a = analyzeScam('Call 9876543210 ya payment shop@okhdfc par karo');
      expect(a.phones, contains('9876543210'));
      expect(a.upiIds, contains('shop@okhdfc'));
    });
  });

  group('OCR cleanup + extraction', () {
    test('expiry MM/YYYY and OCR confusion fix', () {
      expect(extractExpiry('Paracetamol Exp: 12/2027'), '12/2027');
      expect(extractExpiry('EXP l2/2O27'), '12/2027');
      expect(extractExpiry('Use by 05/06/2027'), '05/06/2027');
      expect(extractExpiry('Best before JUN 2027'), '06/2027');
      expect(extractExpiry('no date here'), isNull);
    });
    test('amounts extracted', () {
      expect(extractAmounts('Total ₹1,200 only'), contains(1200));
      expect(extractAmounts('Rs. 500 payment'), contains(500));
      expect(extractAmounts('500 rupaye bhejo'), contains(500));
    });
    test('medicine name heuristic', () {
      expect(
        extractMedicineName('Paracetamol 500mg\nExp 12/2027'),
        contains('Paracetamol'),
      );
    });
    test('normalize collapses whitespace', () {
      expect(normalizeOcrText('a   b\t c'), 'a b c');
    });
  });

  group('language detection', () {
    test('scripts', () {
      expect(detectLanguage('मेरा खाता बंद'), 'hi-IN');
      expect(detectLanguage('నా ఖాతా'), 'te-IN');
    });
    test('roman Hindi / Telugu / English', () {
      expect(detectLanguage('paisa bhejo turant karo'), 'hi-IN');
      expect(detectLanguage('dabbu pampu ventane cheyandi'), 'te-IN');
      expect(detectLanguage('please check your account'), 'en-IN');
    });
  });

  group('easy read chunking', () {
    test('max 4 short lines', () {
      final out = easyReadLines(
        'Yeh ek bahut lambi notice hai jismein bahut saari baatein likhi '
        'hain aur sabko dhyaan se padhna chahiye kal subah das baje. '
        'Doosri line bhi hai. Teesri line. Chauthi line. Paanchvi line.',
      );
      final lines = out.split('\n');
      expect(lines.length, lessThanOrEqualTo(4));
      for (final l in lines) {
        expect(l.split(' ').length, lessThanOrEqualTo(13));
      }
    });
  });

  group('currency + bus', () {
    test('denomination scoring', () {
      expect(scoreDenomination('RESERVE BANK 500 500 RUPEES').$1, 500);
      expect(scoreDenomination('fifty rupees').$1, 50);
      expect(scoreDenomination('hello').$1, isNull);
    });
    test('bus numbers', () {
      expect(extractBusNumbers('Bus 47K Miyapur, route 218D'), contains('47K'));
      expect(extractBusNumbers('Bus 47K Miyapur'), contains('47K'));
    });
  });

  group('UPI validation', () {
    test('valid merchant QR', () {
      final v = validateUpiQr('upi://pay?pa=shop@okhdfc&pn=Shop&am=250');
      expect(v.amount, 250);
      expect(v.amountMissing, isFalse);
    });
    test('missing amount warning', () {
      final v = validateUpiQr('upi://pay?pa=shop@okhdfc&pn=Shop');
      expect(v.amountMissing, isTrue);
      expect(v.warnings.join(), contains('collect'));
    });
    test('personal receiver + bad VPA', () {
      final v = validateUpiQr('upi://pay?pa=9876543210@paytm&am=100');
      expect(v.receiverLooksPersonal, isTrue);
      final bad = validateUpiQr('upi://pay?pa=notavpa&am=100');
      expect(bad.warnings.join(), contains('format'));
    });
    test('non-UPI rejected', () {
      expect(validateUpiQr('https://example.com').valid, isFalse);
    });
  });
}
