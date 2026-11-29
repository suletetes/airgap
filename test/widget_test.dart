import 'dart:convert';
import 'dart:io';

import 'package:airgap/data/app_check_state.dart';
import 'package:airgap/data/app_config.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/data/local_context_store.dart';
import 'package:airgap/data/triage_repository.dart';
import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:airgap/domain/verdict.dart';
import 'package:airgap/presentation/errors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bridgeChannel = MethodChannel('com.airgap.airgap/hybrid_ai');

Map<String, dynamic> _reply({
  String transmitted = 'NOTHING',
  String source = 'ON_DEVICE',
}) {
  return {
    'verdictJson': jsonEncode({
      'risk': 'LIKELY_SCAM',
      'reason': 'r',
      'nextAction': 'a',
      'confidence': 0.5,
    }),
    'source': source,
    'requestedMode': 'ONLY_ON_DEVICE',
    'effectiveMode': 'ONLY_ON_DEVICE',
    'modelName': 'on-device / STABLE',
    'latencyMs': 12,
    'deviceStatus': 'AVAILABLE',
    'transmitted': transmitted,
    'fallbackReason': 'private',
    'groundingSources': const [],
  };
}

HybridResult _result({
  InferenceSource source = InferenceSource.onDevice,
  TransmittedData transmitted = TransmittedData.nothing,
}) {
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Tests exercise an app that started successfully, including attestation.
  AppCheckState.activated = true;

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bridgeChannel, null);
  });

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

    test('very long input forces cloud-only for cloud-capable modes', () {
      final longText = 'a' * 20000;
      expect(
        repo.resolveMode(InferenceMode.preferOnDevice, longText, false),
        InferenceMode.onlyInCloud,
      );
    });

    test('very long input NEVER downgrades ONLY_ON_DEVICE to cloud', () {
      final longText = 'a' * 20000;
      expect(
        () => repo.resolveMode(InferenceMode.onlyOnDevice, longText, false),
        throwsA(
          isA<InferencePolicyException>().having(
            (e) => e.code,
            'code',
            'ON_DEVICE_TOO_LONG',
          ),
        ),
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
    test('true only for local execution with nothing transmitted', () {
      expect(_result().isPrivate, isTrue);
      expect(_result(source: InferenceSource.inCloud).isPrivate, isFalse);
      expect(_result(transmitted: TransmittedData.fullText).isPrivate, isFalse);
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

  group('configuration parity', () {
    test('compiled defaults match the Remote Config template', () {
      final template =
          jsonDecode(File('remote_config.json').readAsStringSync())
              as Map<String, dynamic>;
      final parameters = template['parameters'] as Map<String, dynamic>;
      expect(parameters.keys.toSet(), AppConfig.defaults.keys.toSet());
      for (final entry in AppConfig.defaults.entries) {
        final parameter = parameters[entry.key] as Map<String, dynamic>;
        final value = parameter['defaultValue'] as Map<String, dynamic>;
        expect(value['value'], entry.value, reason: entry.key);
      }
    });
  });

  group('LocalContextStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('adds, de-duplicates, and removes items', () async {
      final store = LocalContextStore.instance;
      await store.load();
      await store.add('  courier  ');
      await store.add('courier');
      expect(store.items, ['courier']);
      await store.remove('courier');
      expect(store.items, isEmpty);
    });

    test('concurrent adds do not lose an item', () async {
      final store = LocalContextStore.instance;
      await store.load();
      await Future.wait([store.add('one'), store.add('two')]);
      expect(store.items, containsAll(['one', 'two']));
    });
  });

  group('TriageRepository.saveHashed', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('stores only keyed digests and caps history at 20', () async {
      final repo = TriageRepository(
        HybridAiBridge.instance,
        AppConfig.instance,
      );
      for (var i = 0; i < 25; i++) {
        await repo.saveHashed('secret message $i', _result());
      }
      final history = await repo.history();
      expect(history, hasLength(20));
      final joined = history.join();
      expect(joined.contains('secret message'), isFalse);
      final first = jsonDecode(history.first) as Map<String, dynamic>;
      expect(first['h'], hasLength(64));
      expect(first.keys.toSet(), {'h', 'r', 's', 'm', 't'});
    });
  });

  group('HybridAiBridge', () {
    test('parses a reply and trusts the native transmitted field', () async {
      MethodCall? captured;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridgeChannel, (call) async {
            captured = call;
            return _reply(transmitted: 'FULL TEXT', source: 'IN_CLOUD');
          });

      final result = await HybridAiBridge.instance.generate(
        text: 'hello',
        mode: InferenceMode.onlyOnDevice,
        requestedMode: InferenceMode.onlyOnDevice,
        localContext: const [],
        deepCheck: false,
        consentGranted: true,
        cloudModelName: 'model',
        onDeviceCategory: 'STABLE',
        promptVersion: 'v1',
      );

      expect(result.transmitted, TransmittedData.fullText);
      expect(result.source, InferenceSource.inCloud);
      expect(result.verdict.risk, 'LIKELY_SCAM');
      final args = captured?.arguments as Map<dynamic, dynamic>;
      expect(args['mode'], 'ONLY_ON_DEVICE');
      expect(args['consentGranted'], isTrue);
    });

    test('omits local context from a cloud-only call', () async {
      late Map<dynamic, dynamic> args;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridgeChannel, (call) async {
            args = call.arguments as Map<dynamic, dynamic>;
            return _reply(transmitted: 'FULL TEXT', source: 'IN_CLOUD');
          });
      final repo = TriageRepository(
        HybridAiBridge.instance,
        AppConfig.instance,
      );
      await repo.run(
        text: 'hello',
        requestedMode: InferenceMode.onlyInCloud,
        deepCheck: false,
        consentGranted: false,
      );
      expect(args['localContext'], isEmpty);
      expect(args['mode'], 'ONLY_IN_CLOUD');
    });

    test('rejects a reply with an unrecognised transmission status', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridgeChannel, (call) async {
            final reply = _reply();
            reply.remove('transmitted');
            return reply;
          });
      expect(
        () => HybridAiBridge.instance.generate(
          text: 'hello',
          mode: InferenceMode.onlyOnDevice,
          requestedMode: InferenceMode.onlyOnDevice,
          localContext: const [],
          deepCheck: false,
          consentGranted: false,
          cloudModelName: 'model',
          onDeviceCategory: 'STABLE',
          promptVersion: 'v1',
        ),
        throwsA(isA<HybridBridgeException>()),
      );
    });

    test('cloud-attempted fallback is never reported as nothing', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridgeChannel, (call) async {
            return _reply(transmitted: 'CLOUD ATTEMPTED', source: 'ON_DEVICE');
          });
      final result = await HybridAiBridge.instance.generate(
        text: 'hello',
        mode: InferenceMode.onlyOnDevice,
        requestedMode: InferenceMode.preferInCloud,
        localContext: const [],
        deepCheck: false,
        consentGranted: false,
        cloudModelName: 'model',
        onDeviceCategory: 'STABLE',
        promptVersion: 'v1',
      );
      expect(result.transmitted, TransmittedData.cloudAttemptedFullText);
      expect(result.isPrivate, isFalse);
    });

    test('source labels accept SDK and wire spellings', () {
      expect(sourceFromWire('In Cloud'), InferenceSource.inCloud);
      expect(sourceFromWire('IN_CLOUD'), InferenceSource.inCloud);
      expect(sourceFromWire('On Device'), InferenceSource.onDevice);
      expect(sourceFromWire('ON_DEVICE'), InferenceSource.onDevice);
      expect(sourceFromWire('bogus'), InferenceSource.unknown);
    });

    test('unknown wire values fail loudly', () {
      expect(() => InferenceMode.fromWire('BOGUS'), throwsArgumentError);
      expect(InferenceMode.maybeFromWire('BOGUS'), isNull);
    });

    test('deep check is refused in private-only mode', () {
      final repo = TriageRepository(
        HybridAiBridge.instance,
        AppConfig.instance,
      );
      expect(
        () => repo.resolveMode(InferenceMode.onlyOnDevice, 'hi', true),
        throwsA(
          isA<InferencePolicyException>().having(
            (e) => e.code,
            'code',
            'PRIVATE_MODE_DEEP_CHECK',
          ),
        ),
      );
    });

    test('cloud modes are refused when App Check is not ready', () async {
      AppCheckState.activated = false;
      addTearDown(() => AppCheckState.activated = true);
      final repo = TriageRepository(
        HybridAiBridge.instance,
        AppConfig.instance,
      );
      expect(
        () => repo.run(
          text: 'hi',
          requestedMode: InferenceMode.onlyInCloud,
          deepCheck: false,
          consentGranted: false,
        ),
        throwsA(
          isA<InferencePolicyException>().having(
            (e) => e.code,
            'code',
            'APP_CHECK_NOT_READY',
          ),
        ),
      );
    });

    test('maps PlatformException codes and missing plugin', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridgeChannel, (call) async {
            throw PlatformException(code: 'BUSY', message: 'busy');
          });
      expect(
        () => HybridAiBridge.instance.checkStatus(),
        throwsA(
          isA<HybridBridgeException>().having((e) => e.code, 'code', 'BUSY'),
        ),
      );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridgeChannel, null);
      expect(
        () => HybridAiBridge.instance.checkStatus(),
        throwsA(
          isA<HybridBridgeException>().having(
            (e) => e.code,
            'code',
            'BRIDGE_MISSING',
          ),
        ),
      );
    });
  });

  group('friendlyError', () {
    test('never returns raw native messages', () {
      expect(
        friendlyError(const HybridBridgeException('internal SDK detail')),
        isNot(contains('internal SDK detail')),
      );
      expect(
        friendlyError(
          const InferencePolicyException(
            'internal detail',
            'ON_DEVICE_TOO_LONG',
          ),
        ),
        contains('Nothing was transmitted'),
      );
    });

    test('does not claim nothing was transmitted for service failures', () {
      expect(
        friendlyError(
          const HybridBridgeException(
            'unavailable',
            code: 'SERVICE_UNAVAILABLE',
          ),
        ),
        isNot(contains('Nothing was transmitted')),
      );
    });
  });
}
