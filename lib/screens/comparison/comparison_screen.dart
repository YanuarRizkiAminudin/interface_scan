import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../models/evaluation_session.dart';
import '../../models/finding.dart';
import '../../models/screenshot_analysis.dart';
import '../../services/image_analysis_service.dart';
import '../../services/ocr_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/safe_file_image.dart';

class ComparisonScreen extends StatefulWidget {
  final EvaluationSession session;

  const ComparisonScreen({super.key, required this.session});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  final _picker = ImagePicker();
  final _storage = StorageService();
  int? _selectedIndex;
  bool _busy = false;

  Future<void> _importRedesign(ScreenshotAnalysis original) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ocr = OcrService();
    try {
      final image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;
      final path = await _storage.manageScreenshot(image.path);
      final metrics = await ImageAnalysisService().analyze(path);
      final text = await ocr.recognize(path);
      if (!mounted) return;
      final session = widget.session;
      setState(() {
        session.redesigns[original.index] =
            ScreenshotAnalysis(
              imagePath: path,
              index: original.index,
              label: 'Redesign of ${original.label}',
            )..recordAnalysis(
              const Uuid().v4(),
              metrics,
              text,
              aiStatus: 'skipped',
            );
        for (final finding in session.findings) {
          if (finding.screenshotIndex == original.index) {
            session.findingResolutions.remove(finding.id);
          }
        }
      });
      await _storage.saveSession(session);
    } catch (_) {
      _message('Could not import, analyze, or save the redesign.');
    } finally {
      try {
        await ocr.close();
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _assessFinding(Finding finding) async {
    var choice = 'Requires further testing';
    var notes = '';
    final assessment = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(finding.title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(
                  isExpanded: true,
                  value: choice,
                  items: [
                    for (final value in [
                      'Resolved',
                      'Partially resolved',
                      'Unresolved',
                      'Requires further testing',
                    ])
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (value) => update(() => choice = value ?? choice),
                ),
                TextField(
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Evidence or testing notes',
                  ),
                  onChanged: (value) => update(() => notes = value.trim()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: notes.isEmpty
                  ? null
                  : () => Navigator.pop(context, '$choice — $notes'),
              child: const Text('Save assessment'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || assessment == null) return;
    final session = widget.session;
    setState(() => session.findingResolutions[finding.id] = assessment);
    try {
      await _storage.saveSession(session);
    } catch (_) {
      _message('Could not save the assessment.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final originals = session.screenshots;
    final selected =
        originals.where((image) => image.index == _selectedIndex).firstOrNull ??
        originals.firstOrNull;
    final redesign = session.redesigns[selected?.index];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Before and after'),
        actions: [
          IconButton(
            tooltip: 'Share evaluation report',
            icon: const Icon(Icons.share_outlined),
            onPressed: () =>
                Share.share(evaluationReport(session), subject: session.name),
          ),
        ],
      ),
      body: selected == null
          ? const Center(
              child: Text('Import an original screenshot to compare.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selected.index,
                  decoration: const InputDecoration(
                    labelText: 'Original screenshot',
                  ),
                  items: [
                    for (final original in originals)
                      DropdownMenuItem(
                        value: original.index,
                        child: Text(original.label),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _selectedIndex = value),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _imagePane('Original', selected)),
                    const SizedBox(width: 12),
                    Expanded(child: _imagePane('Redesign', redesign)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_busy) const LinearProgressIndicator(),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _importRedesign(selected),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    redesign == null
                        ? 'Import matching redesign'
                        : 'Replace redesign',
                  ),
                ),
                if (session.redesignImagePath != null && redesign == null)
                  const Text(
                    'A legacy redesign is unpaired. Re-import the matching image for this original.',
                  ),
                const SizedBox(height: 16),
                for (final row in metricComparison(selected, redesign))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(row),
                  ),
                const Divider(),
                Text(
                  'Prioritized findings',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final finding in session.acceptedFindings.where(
                  (finding) =>
                      finding.screenshotIndex == null ||
                      finding.screenshotIndex == selected.index,
                ))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(finding.title),
                    subtitle: Text(
                      '${finding.recommendation}\n${session.findingResolutions[finding.id] ?? "Awaiting assessment"}',
                    ),
                    trailing:
                        redesign != null &&
                            finding.screenshotIndex == selected.index
                        ? const Icon(Icons.rate_review_outlined)
                        : null,
                    onTap:
                        redesign != null &&
                            finding.screenshotIndex == selected.index
                        ? () => _assessFinding(finding)
                        : null,
                  ),
              ],
            ),
    );
  }

  Widget _imagePane(String title, ScreenshotAnalysis? screenshot) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title),
      const SizedBox(height: 4),
      if (screenshot == null)
        const Text('Awaiting image')
      else
        AspectRatio(
          aspectRatio: 0.65,
          child: SafeFileImage(
            path: screenshot.imagePath,
            fit: BoxFit.contain,
            fallback: const Center(child: Text('Image unavailable')),
          ),
        ),
    ],
  );
}

Iterable<String> metricComparison(
  ScreenshotAnalysis original,
  ScreenshotAnalysis? redesign,
) sync* {
  final before = original.visualMetrics;
  final after = redesign?.visualMetrics;
  final comparable =
      before != null && after != null && before.isComparableWith(after);
  final originalValues = before?.measurements ?? const <String, double>{};
  final redesignValues = after?.measurements ?? const <String, double>{};
  final metricNames = {...originalValues.keys, ...redesignValues.keys};
  if (metricNames.isEmpty) yield 'Measurements unavailable.';
  for (final name in metricNames) {
    final first = originalValues[name];
    final second = redesignValues[name];
    if (second == null) {
      yield '$name · ${first?.toStringAsFixed(3) ?? "—"}';
      continue;
    }
    final delta = first != null && comparable
        ? (second - first).toStringAsFixed(3)
        : 'unavailable';
    yield '$name · ${first?.toStringAsFixed(3) ?? "—"} → ${second.toStringAsFixed(3)} · Δ $delta';
  }
  if (before != null && after != null && !comparable) {
    yield 'Both images need measurements from the same engine to compute deltas.';
  }
}

String evaluationReport(EvaluationSession session) {
  final report = StringBuffer('# ${session.name}\n\n')
    ..writeln('Application: ${session.appName}')
    ..writeln('Main task: ${session.mainTask}')
    ..writeln(
      'Method: image metrics, ML Kit Latin OCR, and human review using Nielsen heuristics.',
    )
    ..writeln('\n## Screenshot evidence');
  for (final original in session.screenshots) {
    final redesign = session.redesigns[original.index];
    report.writeln('\n### ${original.label}');
    report.writeln(
      'Original engine: ${original.visualMetrics?.engine ?? "Unknown"}',
    );
    report.writeln(
      'Original OCR: ${original.ocrResult?.aiSummary ?? "Unavailable"}',
    );
    if (redesign != null) {
      report.writeln('Paired image: ${redesign.label}');
      report.writeln(
        'Redesign engine: ${redesign.visualMetrics?.engine ?? "Unknown"}',
      );
      report.writeln(
        'Redesign OCR: ${redesign.ocrResult?.aiSummary ?? "Unavailable"}',
      );
    }
    for (final row in metricComparison(original, redesign)) {
      report.writeln('- $row');
    }
  }
  report.writeln('\n## Prioritized accepted findings');
  for (final finding in session.acceptedFindings) {
    report.writeln(
      '\n- H${finding.heuristicId} · Severity ${finding.severity} · ${finding.title}',
    );
    report.writeln('  Evidence: ${finding.reason}');
    for (final evidence in finding.evidence) {
      report.writeln('  - ${evidence['type']}: ${evidence['description']}');
    }
    if (finding.possibleImpact != null) {
      report.writeln('  Possible impact: ${finding.possibleImpact}');
    }
    if (finding.requiresInteractionTesting) {
      report.writeln('  Requires interaction testing.');
    }
    report.writeln('  Recommendation: ${finding.recommendation}');
    report.writeln(
      '  Resolution: ${session.findingResolutions[finding.id] ?? "Awaiting assessment"}',
    );
    if (finding.evaluatorNote != null) {
      report.writeln('  Evaluator note: ${finding.evaluatorNote}');
    }
  }
  if (session.notes != null) {
    report.writeln('\nEvaluator notes: ${session.notes}');
  }
  report.writeln(
    '\nMetric deltas describe image changes. Interaction-dependent conclusions require testing.',
  );
  return report.toString();
}
