import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/ocr_result.dart';

/// Uses the bundled Latin recognizer on Android and iOS.
class OcrService {
  final TextRecognizer? _recognizer =
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)
      ? TextRecognizer(script: TextRecognitionScript.latin)
      : null;

  Future<OcrResult> recognize(String imagePath) async {
    final recognizer = _recognizer;
    if (recognizer == null) return _unavailable(OcrStatus.unsupportedPlatform);
    final RecognizedText recognized;
    try {
      recognized = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
    } on Exception catch (error) {
      final message = error.toString().toLowerCase();
      return _unavailable(
        message.contains('model') &&
                (message.contains('download') ||
                    message.contains('unavailable'))
            ? OcrStatus.modelUnavailable
            : OcrStatus.failed,
      );
    }

    final lines = <OcrTextBlock>[];
    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        final bounds = line.boundingBox;
        lines.add(
          OcrTextBlock(
            text: line.text,
            left: bounds.left,
            top: bounds.top,
            width: bounds.width,
            height: bounds.height,
            confidence: line.confidence,
          ),
        );
      }
    }
    return OcrResult(
      fullText: recognized.text.trim(),
      blocks: lines,
      blockCount: lines.length,
    );
  }

  OcrResult _unavailable(OcrStatus status) => OcrResult(
    fullText: '',
    blocks: const [],
    blockCount: 0,
    recordedStatus: status,
  );

  Future<void> close() async {
    await _recognizer?.close();
  }
}
