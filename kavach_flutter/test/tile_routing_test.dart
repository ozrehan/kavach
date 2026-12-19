// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/client.dart';
import 'package:kavach/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(initializeClient);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const KavachApp());
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> tapTile(WidgetTester tester, String label) async {
    final finder = find.text(label).first;
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(tester.getCenter(finder));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 700));
  }

  testWidgets('Medicine tile opens Reminders page, not Agent', (tester) async {
    await openHome(tester);
    await tapTile(tester, 'Medicine\nReminders');
    expect(find.text('Medicine Reminders'), findsWidgets);
    expect(find.text('Add reminder'), findsOneWidget);
    expect(find.text('Run Agent'), findsNothing);
  });

  testWidgets('Family tile opens Family page, not Agent', (tester) async {
    await openHome(tester);
    await tapTile(tester, 'Family');
    expect(find.text('Save contact'), findsOneWidget);
    expect(find.text('Run Agent'), findsNothing);
  });

  testWidgets('For Old People tile opens Elder page', (tester) async {
    await openHome(tester);
    await tapTile(tester, 'For Old\nPeople');
    expect(find.text('For Old People'), findsWidgets);
    expect(find.text('Call Family'), findsOneWidget);
    expect(find.text('Scam Warning'), findsOneWidget);
    expect(find.text('SOS Help'), findsOneWidget);
  });

  testWidgets('Dyslexia tab opens Easy Reader with converter', (tester) async {
    await openHome(tester);
    await tester.tap(find.text('Dyslexia'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Easy Reader'), findsOneWidget);
    expect(find.text('Upload image / PDF / PPT'), findsOneWidget);
    expect(find.text('Read aloud'), findsOneWidget);
  });
}
