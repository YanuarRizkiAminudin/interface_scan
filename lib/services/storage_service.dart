import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/evaluation_session.dart';
import 'storage_service_io.dart'
    if (dart.library.html) 'storage_service_web.dart'
    as platform;

/// Local evaluation storage.
/// On web: uses SharedPreferences only (no dart:io, no secure storage).
class StorageService {
  static Future<void> _pendingWrite = Future.value();

  Future<void> _queueWrite(Future<void> Function() operation) {
    final result = _pendingWrite.then((_) => operation());
    _pendingWrite = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace trace) {},
    );
    return result;
  }

  static const String _indexKey = 'session_index';
  static const String _apiKeySecureKey = 'gemini_api_key';
  static const String _apiKeyPrefKey = 'gemini_api_key_web';

  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // ── API key ───────────────────────────────────────────────────────────────

  Future<String> getApiKey() async {
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString(_apiKeyPrefKey) ?? '';
      }
      return await _secure.read(key: _apiKeySecureKey) ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        if (trimmed.isEmpty) {
          await prefs.remove(_apiKeyPrefKey);
        } else {
          await prefs.setString(_apiKeyPrefKey, trimmed);
        }
        return;
      }
      if (trimmed.isEmpty) {
        await _secure.delete(key: _apiKeySecureKey);
      } else {
        await _secure.write(key: _apiKeySecureKey, value: trimmed);
      }
    } catch (_) {}
  }

  // ── Session storage ───────────────────────────────────────────────────────

  Future<String> manageScreenshot(String path) =>
      platform.manageScreenshot(path);

  Future<void> saveSession(EvaluationSession session) {
    session.updatedAt = DateTime.now();
    final snapshot = EvaluationSession.fromJsonString(session.toJsonString());
    return _queueWrite(() => _saveSession(snapshot));
  }

  Future<void> _saveSession(EvaluationSession session) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_${session.id}', session.toJsonString());
      await _addToIndex(session.id);
      return;
    }
    await platform.saveSessionFile(session);
    await _addToIndex(session.id);
  }

  Future<EvaluationSession?> loadSession(String id) async {
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('session_$id');
        if (raw != null) return EvaluationSession.fromJsonString(raw);
        return null;
      }
      final raw = await platform.loadSessionFile(id);
      if (raw != null) return EvaluationSession.fromJsonString(raw);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<EvaluationSession>> loadAllSessions() async {
    final ids = await _getIndex();
    final local = <EvaluationSession>[];
    for (final id in ids) {
      final s = await loadSession(id);
      if (s != null) local.add(s);
    }
    local.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return local;
  }

  Future<void> deleteSession(String id) =>
      _queueWrite(() => _deleteSession(id));

  Future<void> _deleteSession(String id) async {
    await _removeFromIndex(id);
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_$id');
      return;
    }
    await platform.deleteSessionFile(id);
  }

  // ── Index ─────────────────────────────────────────────────────────────────

  Future<List<String>> _getIndex() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_indexKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>).cast<String>();
  }

  Future<void> _addToIndex(String id) async {
    final ids = await _getIndex();
    if (!ids.contains(id)) ids.add(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_indexKey, jsonEncode(ids));
  }

  Future<void> _removeFromIndex(String id) async {
    final ids = await _getIndex();
    ids.remove(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_indexKey, jsonEncode(ids));
  }
}
