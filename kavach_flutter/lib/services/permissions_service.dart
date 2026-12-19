import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Microphone permission status + request, via MainActivity.
/// Accessibility and overlay have their own services.
class PermissionsService {
  static const _channel = MethodChannel('kavach/permissions');

  Future<bool> _bool(String method, [Map<String, Object?>? args]) async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>(method, args) == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> micGranted() => _bool('check', {'name': 'mic'});

  /// Shows the Android permission dialog; callers re-check on resume.
  Future<bool> requestMic() => _bool('request', {'name': 'mic'});

  /// Opens Kavach's Android app-settings page (all permissions).
  Future<bool> openAppSettings() => _bool('openAppSettings');
}

final permissionsService = PermissionsService();
