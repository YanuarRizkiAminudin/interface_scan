import 'dart:convert';

/// A single text block extracted by ML Kit OCR.
class OcrTextBlock {
  final String text;
  final double left;
  final double top;
  final double width;
  final double height;
  final double? confidence;

  const OcrTextBlock({
    required this.text,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.confidence,
  });

  Map<String, dynamic> toJson() => {
    'text': text,
    'left': left,
    'top': top,
    'width': width,
    'height': height,
    if (confidence != null) 'confidence': confidence,
  };

  factory OcrTextBlock.fromJson(Map<String, dynamic> json) => OcrTextBlock(
    text: json['text'] as String,
    left: (json['left'] as num).toDouble(),
    top: (json['top'] as num).toDouble(),
    width: (json['width'] as num).toDouble(),
    height: (json['height'] as num).toDouble(),
    confidence: json['confidence'] != null
        ? (json['confidence'] as num).toDouble()
        : null,
  );
}

enum OcrStatus {
  recognized,
  empty,
  modelUnavailable,
  unsupportedPlatform,
  failed,
  legacyUnknown,
}

/// The aggregated OCR result for one screenshot.
class OcrResult {
  final String fullText;
  final List<OcrTextBlock> blocks;
  final int blockCount;

  final OcrStatus? recordedStatus;
  OcrStatus get status =>
      recordedStatus ??
      (fullText.trim().isEmpty ? OcrStatus.empty : OcrStatus.recognized);

  const OcrResult({
    this.recordedStatus,
    required this.fullText,
    required this.blocks,
    required this.blockCount,
  });

  /// Returns a plain summary for feeding to the AI service.
  String get aiSummary {
    if (status != OcrStatus.recognized) return 'OCR status: $status';
    final preview = fullText.length > 600
        ? '${fullText.substring(0, 600)}…'
        : fullText;
    return 'OCR detected $blockCount text block(s).\nText preview:\n$preview';
  }

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'fullText': fullText,
    'blocks': blocks.map((b) => b.toJson()).toList(),
    'blockCount': blockCount,
  };

  factory OcrResult.fromJson(Map<String, dynamic> json) => OcrResult(
    recordedStatus: json['status'] != null
        ? OcrStatus.values.byName(json['status'] as String)
        : (json['fullText'] as String).trim().isEmpty
        ? OcrStatus.legacyUnknown
        : OcrStatus.recognized,
    fullText: json['fullText'] as String,
    blocks: (json['blocks'] as List<dynamic>)
        .map((b) => OcrTextBlock.fromJson(b as Map<String, dynamic>))
        .toList(),
    blockCount: json['blockCount'] as int,
  );

  String toJsonString() => jsonEncode(toJson());
  factory OcrResult.fromJsonString(String s) =>
      OcrResult.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
