import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _baseUrlKey = 'api_base_url';
  static const String firebaseScheme = 'firebase://h-awp-5e38c';
  static const String firebaseProjectId = 'h-awp-5e38c';
  static const String firebaseApiKey = 'AIzaSyAJUzCRGFc50bAMa5dUN58lHFcL8rNC2hc';

  static String get defaultBaseUrl {
    if (kIsWeb) return firebaseScheme;
    return firebaseScheme;
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    await prefs.setString(
      _baseUrlKey,
      cleaned.isEmpty ? firebaseScheme : cleaned,
    );
  }
}
