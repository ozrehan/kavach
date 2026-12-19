import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Which optional AI key the user saved in Settings.
enum ApiKeyKind { gemini, gnani }

extension ApiKeyKindInfo on ApiKeyKind {
  String get storageKey => switch (this) {
    ApiKeyKind.gemini => 'kavach_gemini_api_key',
    ApiKeyKind.gnani => 'kavach_gnani_api_key',
  };

  String get label => switch (this) {
    ApiKeyKind.gemini => 'Gemini API key',
    ApiKeyKind.gnani => 'Gnani API key',
  };
}

/// Trims pasted whitespace/newlines. Keys are never logged anywhere.
String normalizeApiKey(String raw) => raw.trim().replaceAll(RegExp(r'\s+'), '');

/// Masked display: only the last 4 characters stay visible.
String maskApiKey(String key) {
  final clean = normalizeApiKey(key);
  if (clean.isEmpty) return 'Not saved';
  if (clean.length <= 4) return '••••';
  return '••••••••${clean.substring(clean.length - 4)}';
}

typedef ApiKeyRead = Future<String?> Function(String key);
typedef ApiKeyWrite = Future<void> Function(String key, String value);
typedef ApiKeyDelete = Future<void> Function(String key);

/// Optional user API keys, stored in the device secure storage
/// (Android Keystore / iOS Keychain via flutter_secure_storage).
///
/// A saved key is sent only to the user's own Kavach server, only on
/// the call that needs it (Gemini planner / Gnani voice). The server
/// never stores or logs it. Server-side `passwords.yaml` keys keep
/// working when the app has none saved.
class ApiKeys extends ChangeNotifier {
  ApiKeys({this._read, this._write, this._delete});

  static const _storage = FlutterSecureStorage();

  final ApiKeyRead? _read;
  final ApiKeyWrite? _write;
  final ApiKeyDelete? _delete;
  final Map<ApiKeyKind, String> _values = {};

  String value(ApiKeyKind kind) => _values[kind] ?? '';
  bool has(ApiKeyKind kind) => value(kind).isNotEmpty;
  String masked(ApiKeyKind kind) => maskApiKey(value(kind));

  /// Null when unset, so callers can omit the parameter entirely.
  String? orNull(ApiKeyKind kind) => has(kind) ? value(kind) : null;

  Future<void> load() async {
    for (final kind in ApiKeyKind.values) {
      try {
        final saved = _read != null
            ? await _read(kind.storageKey)
            : await _storage.read(key: kind.storageKey);
        _values[kind] = normalizeApiKey(saved ?? '');
      } catch (_) {
        _values[kind] = '';
      }
    }
    notifyListeners();
  }

  Future<void> save(ApiKeyKind kind, String raw) async {
    final clean = normalizeApiKey(raw);
    if (clean.isEmpty) {
      await remove(kind);
      return;
    }
    if (_write != null) {
      await _write(kind.storageKey, clean);
    } else {
      await _storage.write(key: kind.storageKey, value: clean);
    }
    _values[kind] = clean;
    notifyListeners();
  }

  Future<void> remove(ApiKeyKind kind) async {
    try {
      if (_delete != null) {
        await _delete(kind.storageKey);
      } else {
        await _storage.delete(key: kind.storageKey);
      }
    } catch (_) {
      // Still clear the in-memory copy below.
    }
    _values[kind] = '';
    notifyListeners();
  }
}

final apiKeys = ApiKeys();
