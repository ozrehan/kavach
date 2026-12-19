// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/services/api_keys.dart';
import 'package:kavach/widgets/api_keys_section.dart';

void main() {
  group('maskApiKey', () {
    test('empty key shows Not saved', () {
      expect(maskApiKey(''), 'Not saved');
      expect(maskApiKey('   '), 'Not saved');
    });

    test('only last 4 characters stay visible', () {
      expect(maskApiKey('AIzaSyExampleKey1234'), '••••••••1234');
      expect(maskApiKey('short'), '••••••••hort');
      expect(maskApiKey('abc'), '••••');
    });

    test('pasted whitespace is stripped', () {
      expect(normalizeApiKey('  abc def\n'), 'abcdef');
    });
  });

  group('ApiKeys save/remove', () {
    test('saves, masks, loads and removes both keys', () async {
      final store = <String, String>{};
      ApiKeys make() => ApiKeys(
        read: (k) async => store[k],
        write: (k, v) async => store[k] = v,
        delete: (k) async => store.remove(k),
      );

      final keys = make();
      await keys.save(ApiKeyKind.gemini, '  gemini-key-9999 ');
      await keys.save(ApiKeyKind.gnani, 'gnani-key-1111');
      expect(keys.has(ApiKeyKind.gemini), isTrue);
      expect(keys.masked(ApiKeyKind.gemini), '••••••••9999');
      expect(keys.orNull(ApiKeyKind.gnani), 'gnani-key-1111');

      final reloaded = make();
      await reloaded.load();
      expect(reloaded.value(ApiKeyKind.gemini), 'gemini-key-9999');

      await reloaded.remove(ApiKeyKind.gemini);
      expect(reloaded.has(ApiKeyKind.gemini), isFalse);
      expect(reloaded.masked(ApiKeyKind.gemini), 'Not saved');
      expect(reloaded.orNull(ApiKeyKind.gemini), isNull);
      expect(store.containsKey(ApiKeyKind.gemini.storageKey), isFalse);
    });

    test('saving an empty key removes it', () async {
      final store = <String, String>{};
      final keys = ApiKeys(
        read: (k) async => store[k],
        write: (k, v) async => store[k] = v,
        delete: (k) async => store.remove(k),
      );
      await keys.save(ApiKeyKind.gnani, 'gnani-key-2222');
      await keys.save(ApiKeyKind.gnani, '   ');
      expect(keys.has(ApiKeyKind.gnani), isFalse);
    });
  });

  testWidgets('API keys section fits a small phone width', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: ApiKeysSection(),
          ),
        ),
      ),
    );
    expect(find.text('API Keys (optional)'), findsOneWidget);
    expect(find.text('Gemini API key'), findsWidgets);
    expect(find.text('Gnani API key'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
