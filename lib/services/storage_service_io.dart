import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/evaluation_session.dart';

Future<void> saveSessionFile(EvaluationSession session) async {
  final file = await _file(session.id);
  await file.writeAsString(session.toJsonString(), flush: true);
}

Future<String?> loadSessionFile(String id) async {
  final file = await _file(id);
  if (await file.exists()) return file.readAsString();
  return null;
}

Future<void> deleteSessionFile(String id) async {
  final file = await _file(id);
  if (await file.exists()) await file.delete();
}

Future<File> _file(String id) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/sessions');
  if (!await dir.exists()) await dir.create(recursive: true);
  return File('${dir.path}/$id.json');
}
