import 'dart:convert';

/// Results from screenshot image processing.
class VisualMetrics {
  /// Ratio of detected edge pixels to total pixels (0.0 – 1.0).
  final double edgeDensity;

  /// Estimated ratio of low-detail / empty-space area (0.0 – 1.0).
  final double lowDetailAreaRatio;

  /// Michelson contrast score (0.0 – 1.0). Higher = more contrast.
  final double contrastScore;

  /// Ratio of detected contour/region count relative to image area.
  final double contourDensity;

  /// Mean luminance of the image (0.0 – 255.0).
  final double meanLuminance;

  /// Image width in pixels.
  final int imageWidth;

  /// Image height in pixels.
  final int imageHeight;

  final String? engine;
  final int? analyzedWidth;
  final int? analyzedHeight;

  const VisualMetrics({
    this.engine,
    this.analyzedWidth,
    this.analyzedHeight,
    required this.edgeDensity,
    required this.lowDetailAreaRatio,
    required this.contrastScore,
    required this.contourDensity,
    required this.meanLuminance,
    required this.imageWidth,
    required this.imageHeight,
  });

  /// A human-readable interpretation of the contrast score.
  String get contrastInterpretation => 'Global Michelson contrast';

  /// A human-readable interpretation of the edge density.
  String get edgeDensityInterpretation => 'Detected edge pixels per pixel';

  /// A human-readable interpretation of the low-detail area ratio.
  String get lowDetailInterpretation => 'Tiles below the variance threshold';

  Map<String, double> get measurements => {
    'Edge pixels (%)': edgeDensity * 100,
    'Low-detail tiles (%)': lowDetailAreaRatio * 100,
    'Global Michelson contrast': contrastScore,
    'Edge regions per 10,000 px': contourDensity,
    'Mean grayscale (0–255)': meanLuminance,
  };

  bool isComparableWith(VisualMetrics other) =>
      engine != null && engine == other.engine;

  Map<String, dynamic> toJson() => {
    if (engine != null) 'engine': engine,
    if (analyzedWidth != null) 'analyzedWidth': analyzedWidth,
    if (analyzedHeight != null) 'analyzedHeight': analyzedHeight,
    'edgeDensity': edgeDensity,
    'lowDetailAreaRatio': lowDetailAreaRatio,
    'contrastScore': contrastScore,
    'contourDensity': contourDensity,
    'meanLuminance': meanLuminance,
    'imageWidth': imageWidth,
    'imageHeight': imageHeight,
  };

  factory VisualMetrics.fromJson(Map<String, dynamic> json) => VisualMetrics(
    engine: json['engine'] as String?,
    analyzedWidth: json['analyzedWidth'] as int?,
    analyzedHeight: json['analyzedHeight'] as int?,
    edgeDensity: (json['edgeDensity'] as num).toDouble(),
    lowDetailAreaRatio: (json['lowDetailAreaRatio'] as num).toDouble(),
    contrastScore: (json['contrastScore'] as num).toDouble(),
    contourDensity: (json['contourDensity'] as num).toDouble(),
    meanLuminance: (json['meanLuminance'] as num).toDouble(),
    imageWidth: json['imageWidth'] as int,
    imageHeight: json['imageHeight'] as int,
  );

  String toJsonString() => jsonEncode(toJson());
  factory VisualMetrics.fromJsonString(String s) =>
      VisualMetrics.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
