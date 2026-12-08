import '../models/evaluation_session.dart';

// Web stub — file I/O not available on web.
// StorageService handles web via SharedPreferences directly.

Future<void> saveSessionFile(EvaluationSession session) async {}

Future<String?> loadSessionFile(String id) async => null;

Future<void> deleteSessionFile(String id) async {}

Future<String> manageScreenshot(String path) async => path;