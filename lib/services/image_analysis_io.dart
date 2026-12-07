import 'dart:io';

List<int>? readImageBytes(String path) {
  final file = File(path);
  if (!file.existsSync()) return null;
  return file.readAsBytesSync();
}
