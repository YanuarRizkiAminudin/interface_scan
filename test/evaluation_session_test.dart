import 'package:flutter_test/flutter_test.dart';
import 'package:interface_scan/models/evaluation_session.dart';
import 'package:interface_scan/models/finding.dart';
import 'package:interface_scan/models/screenshot_analysis.dart';

void main() {
  test('review survives re-analysis, removal, and reload', () {
    final now = DateTime.utc(2026);
    final reviewed = Finding(
      id: 'reviewed',
      heuristicId: 8,
      title: 'Visual hierarchy',
      reason: 'Two actions have the same styling.',
      recommendation: 'Distinguish the primary action.',
      confidence: 0.8,
      screenshotIndex: 2,
      severity: 3,
      severityConfirmed: true,
      status: FindingStatus.accepted,
      evaluatorNote: 'Confirm with an interaction test.',
    );
    final session = EvaluationSession(
      id: 'session',
      name: 'Evaluation',
      createdAt: now,
      updatedAt: now,
      screenshots: [ScreenshotAnalysis(imagePath: 'screen.png', index: 2)],
      findings: [reviewed],
    );

    session.mergeSuggestions([
      reviewed.copyWith(id: 'new', severity: 1, status: FindingStatus.pending),
    ]);
    expect(session.findings.single.id, 'reviewed');
    expect(session.acceptedFindings.single.severity, 3);

    session.archiveScreenshotAt(0);
    final restored = EvaluationSession.fromJsonString(session.toJsonString());
    expect(restored.nextScreenshotIndex, 3);
    expect(restored.archivedScreenshots.single.imagePath, 'screen.png');
    expect(restored.findings.single.evaluatorNote, reviewed.evaluatorNote);
    expect(restored.isFindingArchived(restored.findings.single), isTrue);
    expect(restored.acceptedFindings, isEmpty);
  });
}
