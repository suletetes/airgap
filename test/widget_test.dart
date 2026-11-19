import 'package:airgap/data/app_config.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/data/triage_repository.dart';
import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:airgap/domain/verdict.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Verdict.fromJson', () {
    test('parses a valid verdict and clamps confidence', () {
      final verdict = Verdict.fromJson({
        'risk': 'LIKELY_SCAM',
        'reason': 'Requests a card number after a failed delivery.',
        'nextAction': 'Do not click the link.',
        'confidence': 1.4,
      });
      expect(verdict.risk, 'LIKELY_SCAM');
      expect(verdict.confidence, 1.0);
      expect(verdict.nextAction, 'Do not click the link.');
    });

    test('falls back to UNKNOWN for an unrecognised risk', () {
      final verdict = Verdict.fromJson({'risk': 'MAYBE', 'reason': 'x'});
      expect(verdict.risk, 'UNKNOWN');
      expect(verdict.nextAction, 'Use caution.');
    });

    test('rejects non-object JSON', () {
      expect(
        () => Verdict.fromJsonString('[]'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('TriageRepository.resolveMode', () {
    final repo = TriageRepository(HybridAiBridge.instance, AppConfig.instance);

    test('deep check forces cloud-only', () {
      expect(
        repo.resolveMode(InferenceMode.preferOnDevice, 'hello', true),
        InferenceMode.onlyInCloud,
      );
    });

    test('very long input forces cloud-only', () {
      final longText = 'a' * 20000;
      expect(
        repo.resolveMode(InferenceMode.preferOnDevice, longText, false),
        InferenceMode.onlyInCloud,
      );
    });

    test('short input preserves requested mode', () {
      expect(
        repo.resolveMode(InferenceMode.onlyOnDevice, 'hello', false),
        InferenceMode.onlyOnDevice,
      );
    });
  });

  group('HybridResult.isPrivate', () {
    HybridResult resultFor(InferenceSource source, TransmittedData transmitted) {
      return HybridResult(
        verdict: const Verdict(
          risk: 'UNKNOWN',
          reason: 'r',
          nextAction: 'a',
          confidence: 0,
        ),
        source: source,
        requestedMode: InferenceMode.preferOnDevice,
        effectiveMode: InferenceMode.onlyOnDevice,
        modelName: 'nano',
        latencyMs: 1,
        transmitted: transmitted,
        fallbackReason: 'why',
        deviceStatus: 'AVAILABLE',
        groundingSources: const [],
      );
    }

    test('true only for local execution with nothing transmitted', () {
      expect(resultFor(InferenceSource.onDevice, TransmittedData.nothing).isPrivate, isTrue);
      expect(resultFor(InferenceSource.inCloud, TransmittedData.nothing).isPrivate, isFalse);
      expect(resultFor(InferenceSource.onDevice, TransmittedData.fullText).isPrivate, isFalse);
    });
  });

  group('inference wire values', () {
    test('all four modes round-trip', () {
      for (final mode in InferenceMode.values) {
        expect(InferenceMode.fromWire(mode.wireValue), mode);
      }
    });

    test('source labels are text, not colour-only', () {
      expect(sourceLabel(InferenceSource.onDevice), 'ON DEVICE');
      expect(sourceLabel(InferenceSource.inCloud), 'IN CLOUD');
      expect(sourceLabel(InferenceSource.unknown), 'UNKNOWN');
    });
  });
}
