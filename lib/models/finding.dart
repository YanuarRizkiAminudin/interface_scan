import 'dart:convert';

/// The human verdict on a single AI-suggested finding.
enum FindingStatus { pending, accepted, rejected }

extension FindingStatusX on FindingStatus {
  String get label {
    switch (this) {
      case FindingStatus.pending:
        return 'Pending';
      case FindingStatus.accepted:
        return 'Accepted';
      case FindingStatus.rejected:
        return 'Rejected';
    }
  }
}

/// One heuristic finding — from AI suggestion or manually added.
class Finding {
  final String id;

  /// Nielsen heuristic number (1–10).
  final int heuristicId;

  /// Short title of the issue.
  final String title;

  /// Explanation of the issue (AI-generated or manually written).
  final String reason;

  /// Actionable recommendation for fixing the issue.
  final String recommendation;

  /// Confidence score (0.0–1.0).
  /// AI findings use AI confidence; manually-added findings use 1.0.
  final double confidence;

  /// 1-based index of the screenshot this finding relates to.
  /// null means it applies to the whole session.
  final int? screenshotIndex;
  final String? analysisRunId;
  final List<Map<String, dynamic>> evidence;
  final Map<String, double>? affectedRegion;
  final String? possibleImpact;
  final bool requiresInteractionTesting;

  /// The specific UI element or area where the issue was detected.
  /// e.g. "Login button", "Navigation bar", "Form field".
  /// Set by AI; evaluator can override during edit.
  String affectedElement;

  /// Current rating, including an unconfirmed legacy rating or suggestion.
  int severity;
  final int? suggestedSeverity;
  final bool severityConfirmed;
  int? get confirmedSeverity => severityConfirmed ? severity : null;

  /// Human verdict: pending / accepted / rejected.
  FindingStatus status;

  /// Optional note added by the evaluator when editing.
  String? evaluatorNote;

  Finding({
    required this.id,
    required this.heuristicId,
    required this.title,
    required this.reason,
    required this.recommendation,
    required this.confidence,
    this.screenshotIndex,
    this.analysisRunId,
    this.evidence = const [],
    this.affectedRegion,
    this.possibleImpact,
    this.requiresInteractionTesting = false,
    this.affectedElement = '',
    this.severity = 2,
    this.suggestedSeverity,
    this.severityConfirmed = false,
    this.status = FindingStatus.pending,
    this.evaluatorNote,
  });

  Finding copyWith({
    String? id,
    int? heuristicId,
    String? title,
    String? reason,
    String? recommendation,
    double? confidence,
    int? screenshotIndex,
    String? analysisRunId,
    String? affectedElement,
    int? severity,
    bool? severityConfirmed,
    FindingStatus? status,
    String? evaluatorNote,
  }) => Finding(
    id: id ?? this.id,
    heuristicId: heuristicId ?? this.heuristicId,
    title: title ?? this.title,
    reason: reason ?? this.reason,
    recommendation: recommendation ?? this.recommendation,
    confidence: confidence ?? this.confidence,
    screenshotIndex: screenshotIndex ?? this.screenshotIndex,
    analysisRunId: analysisRunId ?? this.analysisRunId,
    evidence: evidence,
    affectedRegion: affectedRegion,
    possibleImpact: possibleImpact,
    requiresInteractionTesting: requiresInteractionTesting,
    affectedElement: affectedElement ?? this.affectedElement,
    severity: severity ?? this.severity,
    suggestedSeverity: suggestedSeverity,
    severityConfirmed: severityConfirmed ?? this.severityConfirmed,
    status: status ?? this.status,
    evaluatorNote: evaluatorNote ?? this.evaluatorNote,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'heuristicId': heuristicId,
    'title': title,
    'reason': reason,
    'recommendation': recommendation,
    'confidence': confidence,
    if (screenshotIndex != null) 'screenshotIndex': screenshotIndex,
    if (analysisRunId != null) 'analysisRunId': analysisRunId,
    if (evidence.isNotEmpty) 'evidence': evidence,
    if (affectedRegion != null) 'affectedRegion': affectedRegion,
    if (possibleImpact != null) 'possibleImpact': possibleImpact,
    if (requiresInteractionTesting) 'requiresInteractionTesting': true,
    'affectedElement': affectedElement,
    'severity': severity,
    if (suggestedSeverity != null) 'suggestedSeverity': suggestedSeverity,
    'severityConfirmed': severityConfirmed,
    'status': status.name,
    if (evaluatorNote != null) 'evaluatorNote': evaluatorNote,
  };

  factory Finding.fromJson(Map<String, dynamic> json) => Finding(
    id: json['id'] as String,
    heuristicId: json['heuristicId'] as int,
    title: json['title'] as String,
    reason: json['reason'] as String,
    recommendation: json['recommendation'] as String,
    confidence: (json['confidence'] as num).toDouble(),
    screenshotIndex: json['screenshotIndex'] as int?,
    analysisRunId: json['analysisRunId'] as String?,
    evidence:
        (json['evidence'] as List?)?.cast<Map<String, dynamic>>() ?? const [],
    affectedRegion: (json['affectedRegion'] as Map<String, dynamic>?)?.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    ),
    possibleImpact: json['possibleImpact'] as String?,
    requiresInteractionTesting:
        json['requiresInteractionTesting'] as bool? ?? false,
    affectedElement: json['affectedElement'] as String? ?? '',
    severity: json['severity'] as int,
    suggestedSeverity: json['suggestedSeverity'] as int?,
    severityConfirmed: json['severityConfirmed'] as bool? ?? false,
    status: FindingStatus.values.byName(json['status'] as String),
    evaluatorNote: json['evaluatorNote'] as String?,
  );

  String toJsonString() => jsonEncode(toJson());
  factory Finding.fromJsonString(String s) =>
      Finding.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
