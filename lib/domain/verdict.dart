import 'dart:convert';

/// Structured result produced by the on-device / cloud model.
class Verdict {
  const Verdict({
    required this.risk,
    required this.reason,
    required this.nextAction,
    required this.confidence,
  });

  final String risk;
  final String reason;
  final String nextAction;
  final double confidence;

  static const allowedRisks = {
    'LIKELY_SCAM',
    'SUSPICIOUS',
    'LIKELY_LEGITIMATE',
    'UNKNOWN',
  };

  factory Verdict.fromJson(Map<String, dynamic> json) {
    final rawRisk = (json['risk'] as String? ?? 'UNKNOWN').toUpperCase();
    final risk = allowedRisks.contains(rawRisk) ? rawRisk : 'UNKNOWN';
    final rawConfidence = json['confidence'];
    final confidence = rawConfidence is num
        ? rawConfidence.clamp(0.0, 1.0).toDouble()
        : 0.0;
    return Verdict(
      risk: risk,
      reason: (json['reason'] as String? ?? 'No reason supplied.').trim(),
      nextAction:
          (json['nextAction'] as String? ?? 'Use caution.').trim(),
      confidence: confidence,
    );
  }

  factory Verdict.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Verdict JSON must be an object');
    }
    return Verdict.fromJson(decoded);
  }

  Map<String, dynamic> toJson() => {
        'risk': risk,
        'reason': reason,
        'nextAction': nextAction,
        'confidence': confidence,
      };
}
