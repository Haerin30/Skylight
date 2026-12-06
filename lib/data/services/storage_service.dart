import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Stateless key-value JSON storage service backed by [SharedPreferences].
class StorageService {
  StorageService({this._prefs});

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<Map<String, dynamic>?> readJsonMap(String key) async {
    final prefs = await _instance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> writeJsonMap(String key, Map<String, dynamic> value) async {
    final prefs = await _instance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<List<Map<String, dynamic>>?> readJsonList(String key) async {
    final prefs = await _instance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> writeJsonList(
    String key,
    List<Map<String, dynamic>> value,
  ) async {
    final prefs = await _instance();
    await prefs.setString(key, jsonEncode(value));
  }
}
