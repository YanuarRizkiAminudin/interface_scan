import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as image;
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import '../models/evaluation_session.dart';

Future<void> saveSessionFile(EvaluationSession session) async {
  final file = await _file(session.id);
  final temporary = File('${file.path}.${const Uuid().v4()}.tmp');
  try {
    final serialized = session.toJsonString();
    final restored = EvaluationSession.fromJsonString(serialized);
    if (restored.id != session.id ||
        restored.screenshotCount != session.screenshotCount ||
        restored.totalFindings != session.totalFindings) {
      throw const FormatException(
        'Evaluation failed serialization validation.',
      );
    }
    await temporary.writeAsString(serialized, flush: true);
    if (await file.exists()) {
      final previous = await file.readAsString();
      final schema =
          (jsonDecode(previous) as Map<String, dynamic>)['schemaVersion'];
      if (schema is int && schema > EvaluationSession.schemaVersion) {
        throw const FormatException('Evaluation uses a newer storage schema.');
      }
      if (schema != EvaluationSession.schemaVersion) {
        final backup = File('${file.path}.legacy.bak');
        if (!await backup.exists()) {
          final backupTemporary = File('${temporary.path}.legacy');
          try {
            await backupTemporary.writeAsString(previous, flush: true);
            await backupTemporary.rename(backup.path);
          } finally {
            if (await backupTemporary.exists()) await backupTemporary.delete();
          }
        }
        if (await backup.readAsString() != previous) {
          throw const FileSystemException(
            'Could not preserve legacy evaluation.',
          );
        }
      }
    }
    await temporary.rename(file.path);
  } finally {
    if (await temporary.exists()) await temporary.delete();
  }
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
  if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
    throw const FormatException('Invalid evaluation identifier.');
  }
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/sessions');
  if (!await dir.exists()) await dir.create(recursive: true);
  return File('${dir.path}/$id.json');
}

Future<String> manageScreenshot(String path) async {
  final source = File(path);
  if (await source.length() > 25 * 1024 * 1024) {
    throw const FormatException('Choose an image smaller than 25 MB.');
  }
  final bytes = await source.readAsBytes();
  final decoder = image.findDecoderForData(bytes);
  final extension = switch (decoder) {
    image.PngDecoder() => 'png',
    image.JpegDecoder() => 'jpg',
    _ => throw const FormatException('Choose a PNG or JPG image.'),
  };
  final metadata = decoder!.startDecode(bytes);
  if (metadata == null || metadata.width * metadata.height > 20000000) {
    throw const FormatException('Image dimensions are invalid or too large.');
  }
  if (decoder.decodeFrame(0) == null) {
    throw const FormatException('The image could not be decoded.');
  }
  final docs = await getApplicationDocumentsDirectory();
  final folder = await Directory(
    '${docs.path}/screenshots',
  ).create(recursive: true);
  final file = File('${folder.path}/${const Uuid().v4()}.$extension');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
