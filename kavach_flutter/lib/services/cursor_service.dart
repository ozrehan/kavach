import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'accessibility_service.dart';
import 'settings.dart';
import 'voice_service.dart';

/// Cursor speed choices shown in Settings.
const cursorSpeeds = ['slow', 'normal', 'fast'];

int cursorDurationMs(String speed) => switch (speed) {
  'slow' => 1400,
  'fast' => 420,
  _ => 820,
};

String cursorSpeedLabel(String speed) => switch (speed) {
  'slow' => 'Slow',
  'fast' => 'Fast',
  _ => 'Normal',
};

/// Floating visible cursor over other apps (Android overlay).
/// Visual only: the real tap comes from the Accessibility service,
/// only after the user enables both permissions. Fails soft with an
/// honest spoken explanation on web/iOS or when a permission is off.
class CursorService {
  static const _channel = MethodChannel('kavach/cursor');

  Future<bool> _bool(String method, [Map<String, Object?>? args]) async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>(method, args) == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canDrawOverlays() => _bool('canDrawOverlays');

  /// Opens the Android overlay-permission screen for Kavach.
  Future<bool> openOverlaySettings() => _bool('openOverlaySettings');

  Future<bool> show() => _bool('showCursor');

  Future<void> hide() async {
    await _bool('hideCursor');
  }

  Future<bool> isShowing() => _bool('isShowingCursor');

  /// True on PIN/OTP/password screens: cursor hides, no tap happens.
  Future<bool> isSecureScreen() => _bool('isSecureScreen');

  /// Bounds centre of the item whose text contains [text].
  Future<({int x, int y})?> locateText(String text) async {
    if (kIsWeb) return null;
    try {
      final point = await _channel.invokeMethod<Map<Object?, Object?>>(
        'locateText',
        {'text': text},
      );
      if (point == null) return null;
      final x = point['x'];
      final y = point['y'];
      if (x is int && y is int) return (x: x, y: y);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Smoothly move the cursor to (x, y), pulse a click ring.
  Future<bool> moveTo(int x, int y) => _bool('moveCursor', {
    'x': x,
    'y': y,
    'durationMs': cursorDurationMs(settings.cursorSpeed),
  });

  /// Demo: cursor visits the four screen corners, then hides.
  Future<bool> demo() async {
    final ok = await _bool('demoCursor', {
      'durationMs': cursorDurationMs(settings.cursorSpeed),
    });
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await hide();
    return ok;
  }

  /// Locate -> narrate -> cursor moves -> tap -> hide.
  /// Returns a spoken status line; never taps PIN/OTP screens.
  Future<String> tapTextWithCursor(String text) async {
    final target = text.trim();
    if (target.isEmpty) return 'Tell me what to tap.';
    if (!await accessibilityService.isEnabled()) {
      return 'First turn Kavach ON in Accessibility Settings. '
          'Then I can tap inside other apps.';
    }
    if (await isSecureScreen()) {
      await hide();
      const msg =
          'This is a PIN or password screen. Cursor hidden. '
          'You enter it yourself; I never do.';
      await say(msg);
      return msg;
    }
    final point = await locateText(target);
    if (point == null) {
      final msg = '"$target" is not on this screen.';
      await say(msg);
      return msg;
    }
    await say('Cursor moving to "$target".');
    final moved = settings.cursorEnabled
        ? await moveTo(point.x, point.y)
        : false;
    final tapped = await accessibilityService.tapText(
      target,
      withCursor: false,
    );
    if (moved) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      await hide();
    }
    final msg = tapped ? '"$target" tapped.' : '"$target" could not be tapped.';
    await say(msg);
    return msg;
  }
}

final cursorService = CursorService();
