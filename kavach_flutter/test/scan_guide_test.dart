import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/services/scan_service.dart';

void main() {
  group('parseLiveGuide', () {
    test('parses obstacle stop JSON', () {
      final g = parseLiveGuide(
        '{"direction":"stop","obstacle":"chair in the middle",'
        '"thing":"chair","distance":"about 2 steps",'
        '"speak":"Stop. Chair in front, about 2 steps."}',
      );
      expect(g.direction, 'stop');
      expect(g.obstacle, 'chair in the middle');
      expect(g.thing, 'chair');
      expect(g.distance, 'about 2 steps');
      expect(g.urgent, isTrue);
    });

    test('parses currency note JSON inside extra text', () {
      final g = parseLiveGuide(
        'Here: {"direction":"straight","obstacle":"",'
        '"thing":"500 rupee currency note","distance":"near",'
        '"speak":"This is a 500 rupee note."} done',
      );
      expect(g.direction, 'straight');
      expect(g.thing, contains('500'));
      expect(g.urgent, isFalse);
    });

    test('raw text fallback never goes silent', () {
      final g = parseLiveGuide('Go left, door ahead.');
      expect(g.direction, 'unclear');
      expect(g.speak, 'Go left, door ahead.');
    });

    test('bad direction becomes unclear', () {
      final g = parseLiveGuide(
        '{"direction":"backwards","speak":"Walk slowly."}',
      );
      expect(g.direction, 'unclear');
      expect(g.speak, 'Walk slowly.');
    });
  });

  group('shouldSpeakGuide throttle', () {
    LiveGuideResult guide(String speak, {bool urgent = false}) =>
        LiveGuideResult(
          direction: urgent ? 'stop' : 'straight',
          obstacle: urgent ? 'wall' : '',
          thing: '',
          distance: '',
          speak: speak,
        );

    test('speaks new guidance', () {
      expect(
        shouldSpeakGuide(
          previous: 'Path clear.',
          next: guide('Turn left.'),
          sinceLastSpoken: const Duration(seconds: 3),
        ),
        isTrue,
      );
    });

    test('does not repeat same line every frame', () {
      expect(
        shouldSpeakGuide(
          previous: 'Path clear.',
          next: guide('Path clear.'),
          sinceLastSpoken: const Duration(seconds: 3),
        ),
        isFalse,
      );
    });

    test('repeats same line after 12 seconds', () {
      expect(
        shouldSpeakGuide(
          previous: 'Path clear.',
          next: guide('Path clear.'),
          sinceLastSpoken: const Duration(seconds: 13),
        ),
        isTrue,
      );
    });

    test('urgent warning speaks when it changes', () {
      expect(
        shouldSpeakGuide(
          previous: 'Path clear.',
          next: guide('Stop. Wall ahead.', urgent: true),
          sinceLastSpoken: const Duration(seconds: 1),
        ),
        isTrue,
      );
    });
  });
}
