import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/evaluation_session.dart';
import 'firebase_service.dart';
import 'storage_service_io.dart' if (dart.library.html) 'storage_service_web.dart' as platform;

/// Offline-first storage with cloud sync.
/// On web: uses SharedPreferences only (no dart:io, no secure storage).
class StorageService {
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

  Future<void> saveSession(EvaluationSession session) async {
    session.updatedAt = DateTime.now();
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_${session.id}', session.toJsonString());
      await _addToIndex(session.id);
      return;
    }
    await platform.saveSessionFile(session);
    await _addToIndex(session.id);
    await FirebaseService.saveSession(session);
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
      return await FirebaseService.loadSession(id);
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
    if (!kIsWeb) {
      final cloud = await FirebaseService.loadAllSessions();
      final localIds = local.map((s) => s.id).toSet();
      for (final cs in cloud) {
        if (!localIds.contains(cs.id)) {
          await platform.saveSessionFile(cs);
          await _addToIndex(cs.id);
          local.add(cs);
        }
      }
    }
    local.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return local;
  }

  Future<void> deleteSession(String id) async {
    await _removeFromIndex(id);
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_$id');
      return;
    }
    await platform.deleteSessionFile(id);
    await FirebaseService.deleteSession(id);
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
