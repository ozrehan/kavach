import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'settings.dart';

/// Android AccessibilityService bridge: the agent's eyes and hands.
///
/// Only works after the user turns Kavach ON in Android Accessibility
/// Settings. Everything fails soft (false / empty) on web, iOS, or
/// when the permission is off.
class AccessibilityService {
  static const _channel = MethodChannel('kavach/accessibility');

  Future<bool> _bool(String method, [Map<String, Object?>? args]) async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>(method, args) == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isEnabled() => _bool('isEnabled');

  /// Opens Android Accessibility Settings so the user can enable Kavach.
  Future<bool> openSettings() => _bool('openSettings');

  /// Visible text of the current screen, or '' if not enabled.
  Future<String> readScreen() async {
    if (kIsWeb) return '';
    try {
      return await _channel.invokeMethod<String>('readScreen') ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Perceived elements: text, description, clickable/editable/
  /// password flags, bounds and bounds centre.
  Future<List<Map<String, Object?>>> readElements() async {
    if (kIsWeb) return const [];
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('readElements');
      return [
        for (final e in raw ?? const [])
          if (e is Map) e.map((k, v) => MapEntry('$k', v)),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Tap the on-screen item whose text/description matches [text].
  /// With [withCursor] the floating cursor glides to it first.
  Future<bool> tapText(String text, {bool? withCursor}) => _bool('tapText', {
    'text': text,
    'withCursor': withCursor ?? settings.cursorEnabled,
  });

  /// Type into the focused / first editable field. Never password.
  Future<bool> typeText(String text) => _bool('typeText', {'text': text});

  Future<bool> scroll() =>
      _bool('scroll', {'withCursor': settings.cursorEnabled});

  Future<bool> scrollUp() => _bool('scrollUp');
  Future<bool> back() => _bool('back');
  Future<bool> home() => _bool('home');

  /// Launch an installed app by visible name or package id.
  Future<bool> openApp(String name) => _bool('openApp', {'name': name});
}

final accessibilityService = AccessibilityService();
