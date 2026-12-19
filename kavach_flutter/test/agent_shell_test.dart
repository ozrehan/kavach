// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/client.dart';
import 'package:kavach/main.dart';
import 'package:kavach/services/agent_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(initializeClient);

  for (final size in [const Size(1400, 900), const Size(390, 844)]) {
    testWidgets('home design + tabs render at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const KavachApp());
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      // Home page exactly like the design image.
      for (final label in [
        'Kavach',
        'EN',
        'Voice Agent',
        'Save',
        'Scan Camera',
        'Family',
        'For Old\nPeople',
        'SOS',
        'Cancel Countdown',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Agent'), findsOneWidget);
      expect(find.text('Dyslexia'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      // Agent tab keeps Talk + STOP.
      await tester.tap(find.text('Agent'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('STOP'), findsOneWidget);
      expect(find.text('TALK'), findsOneWidget);
    });
  }

  testWidgets('scan tile opens universal Scan Camera page', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const KavachApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(tester.getCenter(find.text('Scan Camera').first));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Read Aloud'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Capture & Read'), findsOneWidget);
  });

  test('local history round-trips with status', () async {
    SharedPreferences.setMockInitialValues({});
    await agentHistory.add(
      AgentHistoryEntry(
        goal: 'Message Amma on WhatsApp: hi',
        status: 'done',
        steps: 6,
        result: 'Task complete',
        at: DateTime(2026, 12, 20, 10, 30),
      ),
    );
    final entries = await agentHistory.load();
    expect(entries.length, 1);
    expect(entries.first.status, 'done');
    expect(entries.first.steps, 6);
    await agentHistory.clear();
    expect(await agentHistory.load(), isEmpty);
  });
}
