import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/ocr_result.dart';

/// Thin wrapper around Google ML Kit Text Recognition v2.
/// On web, returns empty result (ML Kit is Android/iOS only).
class OcrService {
  TextRecognizer? _recognizer;

  OcrService() {
    if (!kIsWeb) {
      _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    }
  }

  Future<OcrResult> recognize(String imagePath) async {
    // ML Kit not supported on web — return empty result
    if (kIsWeb || _recognizer == null) {
      return OcrResult(fullText: '', blocks: [], blockCount: 0);
    }

    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _recognizer!.processImage(inputImage);

    final blocks = <OcrTextBlock>[];
    final fullTextBuffer = StringBuffer();

    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        final bb = line.boundingBox;
        blocks.add(OcrTextBlock(
          text: line.text,
          left: bb.left,
          top: bb.top,
          width: bb.width,
          height: bb.height,
          confidence: line.confidence,
        ));
        fullTextBuffer.writeln(line.text);
      }
    }

    return OcrResult(
      fullText: fullTextBuffer.toString().trim(),
      blocks: blocks,
      blockCount: blocks.length,
    );
  }

  Future<void> close() async {
    await _recognizer?.close();
  }
}
