import 'package:flutter_test/flutter_test.dart';
import 'package:interface_scan/models/evaluation_session.dart';
import 'package:interface_scan/models/finding.dart';
import 'package:interface_scan/screens/comparison/comparison_screen.dart';
import 'package:interface_scan/models/ocr_result.dart';
import 'package:interface_scan/models/screenshot_analysis.dart';
import 'package:interface_scan/models/visual_metrics.dart';

void main() {
  test('redesigns remain paired to independent original screenshots', () {
    final now = DateTime.utc(2026);
    final first = ScreenshotAnalysis(imagePath: 'first.png', index: 1);
    final second = ScreenshotAnalysis(imagePath: 'second.png', index: 2);
    final session = EvaluationSession(
      id: 'example',
      name: 'Two redesigns',
      createdAt: now,
      updatedAt: now,
      screenshots: [second, first],
      redesigns: {
        1: ScreenshotAnalysis(imagePath: 'first-redesign.png', index: 1),
        2: ScreenshotAnalysis(imagePath: 'second-redesign.png', index: 2),
      },
      findingResolutions: {'finding': 'Requires further testing'},
      redesignImagePath: 'unpaired-legacy.png',
    );
    final restored = EvaluationSession.fromJsonString(session.toJsonString());
    expect(
      restored.redesigns[restored.screenshots.first.index]?.imagePath,
      'second-redesign.png',
    );
    expect(
      restored.redesigns[restored.screenshots.last.index]?.imagePath,
      'first-redesign.png',
    );
    expect(restored.redesignImagePath, 'unpaired-legacy.png');
    expect(restored.findingResolutions['finding'], 'Requires further testing');
  });

  test(
    'OCR status distinguishes blank, recognized and unavailable results',
    () {
      for (final status in OcrStatus.values) {
        final result = OcrResult(
          fullText: status == OcrStatus.recognized ? 'Continue' : '',
          blocks: const [],
          blockCount: 0,
          recordedStatus: status,
        );
        expect(OcrResult.fromJsonString(result.toJsonString()).status, status);
      }
      expect(
        OcrResult.fromJson({
          'fullText': '',
          'blocks': [],
          'blockCount': 0,
        }).status,
        OcrStatus.legacyUnknown,
      );
    },
  );

  test('only measurements from a known matching engine are comparable', () {
    VisualMetrics metrics(String? engine) => VisualMetrics(
      edgeDensity: 0.25,
      lowDetailAreaRatio: 0.5,
      contrastScore: 0.3,
      contourDensity: 8,
      meanLuminance: 50,
      imageWidth: 64,
      imageHeight: 64,
      engine: engine,
    );
    expect(metrics(null).isComparableWith(metrics(null)), isFalse);
    expect(metrics('Dart').isComparableWith(metrics('OpenCV')), isFalse);
    expect(metrics('OpenCV').isComparableWith(metrics('OpenCV')), isTrue);
    expect(metrics('OpenCV').measurements['Edge pixels (%)'], 25);
  });

  test('report exports paired deltas, context, and human assessments', () {
    VisualMetrics metrics(double edges) => VisualMetrics(
      engine: 'OpenCV 4.12.0',
      edgeDensity: edges,
      lowDetailAreaRatio: 0.5,
      contrastScore: 0.2,
      contourDensity: 3,
      meanLuminance: 50,
      imageWidth: 64,
      imageHeight: 64,
    );
    final now = DateTime.utc(2026);
    final session = EvaluationSession(
      id: 'export',
      name: 'Checkout evaluation',
      appName: 'Shop',
      mainTask: 'Submit order',
      createdAt: now,
      updatedAt: now,
      screenshots: [
        ScreenshotAnalysis(
          imagePath: 'before.png',
          index: 2,
          visualMetrics: metrics(0.2),
        ),
      ],
      redesigns: {
        2: ScreenshotAnalysis(
          imagePath: 'after.png',
          index: 2,
          label: 'Simplified checkout',
          visualMetrics: metrics(0.1),
        ),
      },
      findings: [
        Finding(
          id: 'f',
          heuristicId: 8,
          title: 'Repeated actions',
          reason: 'Actions use identical labels.',
          recommendation: 'Use one call to action.',
          confidence: 1,
          screenshotIndex: 2,
          severity: 3,
          severityConfirmed: true,
          status: FindingStatus.accepted,
        ),
      ],
      findingResolutions: {'f': 'Resolved — the duplicate button was removed.'},
    );
    final report = evaluationReport(session);
    expect(report, contains('Checkout evaluation'));
    expect(report, contains('Submit order'));
    expect(report, contains('Simplified checkout'));
    expect(report, contains('Δ -10.000'));
    expect(report, contains('Severity 3'));
    expect(report, contains('the duplicate button was removed'));
  });
}
