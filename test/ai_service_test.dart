import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:interface_scan/models/ocr_result.dart';
import 'package:interface_scan/models/visual_metrics.dart';
import 'package:interface_scan/services/ai_service.dart';

void main() {
  late Directory folder;
  late File screenshot;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('interfacescan-ai-');
    screenshot = await File(
      '${folder.path}/screen.png',
    ).writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);
  });
  tearDown(() => folder.delete(recursive: true));

  Future<dynamic> request(String providerResult) =>
      AiService(
        apiKey: 'test-key',
        client: MockClient((request) async {
          expect(request.url.queryParameters, isEmpty);
          expect(request.headers['x-goog-api-key'], 'test-key');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final parts = body['contents'][0]['parts'] as List;
          expect(parts[0]['text'], contains('Synthetic screen'));
          expect(parts[1]['inlineData']['mimeType'], 'image/png');
          expect(
            base64Decode(parts[1]['inlineData']['data']),
            screenshot.readAsBytesSync(),
          );
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': providerResult},
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }),
      ).getSuggestions(
        imagePath: screenshot.path,
        screenshotLabel: 'Synthetic screen',
        screenshotIndex: 7,
        metrics: const VisualMetrics(
          edgeDensity: 0,
          lowDetailAreaRatio: 1,
          contrastScore: 0,
          contourDensity: 0,
          meanLuminance: 0,
          imageWidth: 64,
          imageHeight: 64,
        ),
        ocrResult: const OcrResult(fullText: '', blocks: [], blockCount: 0),
      );

  const validFinding = {
    'heuristicId': 8,
    'title': 'Visual hierarchy',
    'affectedElement': 'Primary action',
    'reason': 'The two visible actions share the same styling.',
    'recommendation': 'Emphasize the primary action.',
    'severity': 2,
    'confidence': 0.5,
    'possibleImpact': 'Users may hesitate before choosing an action.',
    'requiresInteractionTesting': true,
    'evidence': [
      {
        'type': 'screenshot',
        'description': 'Two visible actions share a style.',
      },
    ],
  };

  test(
    'sends image bytes and binds findings to the request screenshot',
    () async {
      final findings = await request(jsonEncode([validFinding]));
      expect(findings.single.screenshotIndex, 7);
      expect(findings.single.suggestedSeverity, 2);
      expect(findings.single.confirmedSeverity, isNull);
      expect(await request('[]'), isEmpty);
    },
  );

  test('rejects malformed JSON and invalid heuristic or severity', () async {
    for (final response in [
      'invalid',
      jsonEncode([
        {...validFinding, 'heuristicId': 11},
      ]),
      jsonEncode([
        {...validFinding, 'severity': -1},
      ]),
    ]) {
      await expectLater(
        request(response),
        throwsA(
          isA<AiException>().having(
            (error) => error.kind,
            'kind',
            AiErrorKind.parseError,
          ),
        ),
      );
    }
  });
}
