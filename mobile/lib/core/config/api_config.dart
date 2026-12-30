import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String serverUrlPrefKey = 'kendalaku_server_url';

  // Bisa diisi saat build: --dart-define=API_BASE_URL=http://IP-LAPTOP:8080
  // (tanpa /api/v1, akhiran ditambahkan otomatis)
  static const String _envBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String? _customBaseUrl;
  static bool _loaded = false;

  static bool get hasCustomUrl =>
      _customBaseUrl != null && _customBaseUrl!.isNotEmpty;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    await loadSavedUrl();
  }

  static Future<void> loadSavedUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(serverUrlPrefKey);
    if (saved != null && saved.trim().isNotEmpty) {
      _customBaseUrl = normalizeServerBase(saved);
    } else {
      _customBaseUrl = null;
    }
    _loaded = true;
  }

  static Future<void> setCustomUrl(String? rawUrl) async {
    final prefs = await SharedPreferences.getInstance();
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      _customBaseUrl = null;
      await prefs.remove(serverUrlPrefKey);
    } else {
      final normalized = normalizeServerBase(rawUrl);
      _customBaseUrl = normalized;
      await prefs.setString(serverUrlPrefKey, normalized);
    }
    _loaded = true;
  }

  static String normalizeServerBase(String rawUrl) {
    var value = rawUrl.trim();
    if (value.isEmpty) return defaultHostUrl;
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'http://$value';
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    if (value.endsWith('/api/v1')) {
      value = value.substring(0, value.length - '/api/v1'.length);
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  static String get defaultHostUrl {
    if (_envBaseUrl.isNotEmpty) {
      return normalizeServerBase(_envBaseUrl);
    }
    if (kIsWeb) {
      return 'http://localhost:8080';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8080';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      default:
        return 'http://localhost:8080';
    }
  }

  static String get displayHostUrl {
    if (hasCustomUrl) {
      return _customBaseUrl!;
    }
    return defaultHostUrl;
  }

  static String get healthCheckUrl => '$displayHostUrl/health';

  static String get baseUrl {
    if (hasCustomUrl) {
      return '${_customBaseUrl!}/api/v1';
    }
    if (_envBaseUrl.isNotEmpty) {
      final host = _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
      return host.endsWith('/api/v1') ? host : '$host/api/v1';
    }
    if (kIsWeb) {
      return 'http://localhost:8080/api/v1';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8080/api/v1';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      default:
        return 'http://localhost:8080/api/v1';
    }
  }

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}