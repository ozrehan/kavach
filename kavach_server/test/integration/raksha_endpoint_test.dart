import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given Raksha endpoint', (sessionBuilder, endpoints) {
    test('scam text returns FRAUD and creates family alert', () async {
      final result = await endpoints.raksha.checkText(
        sessionBuilder,
        'OTP bhejo warna account band ho jayega, turant payment karo',
        'elder',
        'hi-IN',
        'text',
        '',
      );
      expect(result.verdict, 'FRAUD');
      final alerts = await endpoints.raksha.listAlerts(sessionBuilder);
      expect(alerts, isNotEmpty);
      expect(alerts.first.verdict, 'FRAUD');
    });

    test('medicine text returns SAFE with expiry spoken', () async {
      final result = await endpoints.raksha.checkText(
        sessionBuilder,
        'Paracetamol 500mg. Exp 12/2027. Din mein do baar khana hai.',
        'blind',
        'hi-IN',
        'camera',
        '',
      );
      expect(result.verdict, 'SAFE');
      expect(result.spokenText, contains('12/2027'));
    });
    test('SOS creates alert with location', () async {
      final result = await endpoints.raksha.sos(
        sessionBuilder,
        'blind',
        'hi-IN',
        '17.385000,78.486700 https://maps.google.com/?q=17.385,78.4867',
      );
      expect(result.verdict, 'SOS');
      final alerts = await endpoints.raksha.listAlerts(sessionBuilder);
      expect(alerts.first.verdict, 'SOS');
      expect(alerts.first.locationText, contains('maps.google.com'));
    });

    test('reminder save and list', () async {
      await endpoints.raksha.addReminder(
        sessionBuilder,
        'Paracetamol',
        'subah 8 baje',
        'hi-IN',
      );
      final rows = await endpoints.raksha.listReminders(sessionBuilder);
      expect(rows.first.name, 'Paracetamol');
    });
  });
}
