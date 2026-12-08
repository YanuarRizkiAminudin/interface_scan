import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:integration_test/integration_test.dart';
import 'package:interface_scan/models/evaluation_session.dart';
import 'package:interface_scan/models/ocr_result.dart';
import 'package:interface_scan/models/screenshot_analysis.dart';
import 'package:interface_scan/services/image_analysis_service.dart';
import 'package:interface_scan/services/ocr_service.dart';
import 'package:interface_scan/services/storage_service.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android analyzes a managed screenshot after removing its source',
    (tester) async {
      final folder = await Directory.systemTemp.createTemp(
        'interfacescan-test-',
      );
      addTearDown(() => folder.delete(recursive: true));
      final source = File('${folder.path}/black.png');
      await source.writeAsBytes(
        image.encodePng(image.Image(width: 64, height: 64)),
      );

      final now = DateTime.now();
      final storage = StorageService();
      final managed = await storage.manageScreenshot(source.path);
      final session = EvaluationSession(
        id: 'integration-${now.microsecondsSinceEpoch}',
        name: 'Synthetic screenshot',
        createdAt: now,
        updatedAt: now,
        screenshots: [ScreenshotAnalysis(imagePath: managed, index: 1)],
      );
      addTearDown(() async {
        await storage.deleteSession(session.id);
        await File(managed).delete();
      });
      await storage.saveSession(session);
      await source.delete();

      final restored = await StorageService().loadSession(session.id);
      expect(restored?.screenshots.single.imagePath, managed);
      final metrics = await ImageAnalysisService().analyze(managed);
      expect(metrics.engine, 'OpenCV 4.12.0');
      expect(metrics.edgeDensity, 0);
      expect(metrics.lowDetailAreaRatio, 1);
      expect(metrics.contrastScore, 0);
      expect(metrics.contourDensity, 0);
      expect(metrics.meanLuminance, 0);

      final ocr = OcrService();
      addTearDown(ocr.close);
      expect((await ocr.recognize(managed)).status, OcrStatus.empty);

      final textImage = image.Image(width: 420, height: 140);
      image.fill(textImage, color: image.ColorRgb8(255, 255, 255));
      image.drawString(
        textImage,
        'CONTINUE',
        font: image.arial48,
        x: 32,
        y: 32,
        color: image.ColorRgb8(0, 0, 0),
      );
      final textFile = File('${folder.path}/text.png');
      await textFile.writeAsBytes(image.encodePng(textImage));
      final result = await ocr.recognize(textFile.path);
      expect(result.status, OcrStatus.recognized);
      expect(result.fullText.toUpperCase(), contains('CONTINUE'));
      expect(
        result.blocks.any((line) => line.width > 0 && line.height > 0),
        isTrue,
      );
    },
  );

  testWidgets('legacy session save retains an original backup across retries', (
    tester,
  ) async {
    final now = DateTime.now();
    final id = 'legacy-test-${now.microsecondsSinceEpoch}';
    final documents = await getApplicationDocumentsDirectory();
    final directory = await Directory(
      '${documents.path}/sessions',
    ).create(recursive: true);
    final file = File('${directory.path}/$id.json');
    final backup = File('${file.path}.legacy.bak');
    final storage = StorageService();
    addTearDown(() async {
      await storage.deleteSession(id);
      if (await backup.exists()) await backup.delete();
    });

    final source = jsonEncode({
      'id': id,
      'name': 'Legacy fixture',
      'createdAt': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
      'originalImagePath': 'legacy.png',
      'redesignImagePath': 'unpaired.png',
    });
    await file.writeAsString(source);
    final legacy = (await storage.loadSession(id))!;
    expect(legacy.screenshots.single.imagePath, 'legacy.png');
    await storage.saveSession(legacy);
    await storage.saveSession(legacy);
    expect(await backup.readAsString(), source);
    expect(jsonDecode(await file.readAsString())['schemaVersion'], 2);
    expect((await storage.loadSession(id))!.redesignImagePath, 'unpaired.png');

    const corrupt = '{invalid';
    await file.writeAsString(corrupt);
    await expectLater(storage.saveSession(legacy), throwsFormatException);
    expect(await file.readAsString(), corrupt);
    expect(await backup.readAsString(), source);
  });
}
