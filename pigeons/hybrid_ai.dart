// Pigeon source of truth for the Flutter <-> Kotlin bridge.
// Regenerate BOTH sides together with the same Pigeon version:
//   dart run pigeon --input pigeons/hybrid_ai.dart \
//     --dart_out lib/data/hybrid_ai_api.g.dart \
//     --kotlin_out android/app/src/main/kotlin/com/airgap/airgap/HybridAiApi.g.kt \
//     --kotlin_package com.airgap.airgap
//
// The hand-written `lib/data/hybrid_ai_bridge.dart` currently implements this
// contract. Keep both in sync until codegen is enabled.
import 'package:pigeon/pigeon.dart';

class ModelStatus {
  String? status;
  String? message;
  bool? warm;
}

class GenerateRequest {
  String? text;
  String? mode;
  /// The user's original selection, preserved for the receipt. [mode] is the
  /// resolved mode actually executed after policy/length checks.
  String? userMode;
  List<String?>? localContext;
  bool? deepCheck;
  String? cloudModelName;
  String? onDeviceCategory;
  String? promptVersion;
}

class GenerateReply {
  String? verdictJson;
  String? source;
  String? requestedMode;
  String? effectiveMode;
  String? fallbackReason;
  String? modelName;
  late int latencyMs;
  String? deviceStatus;
  String? transmitted;
  List<String?>? groundingSources;
}

@HostApi()
abstract class HybridAiHostApi {
  @async
  ModelStatus checkStatus();

  @async
  ModelStatus downloadModel();

  @async
  Map<String?, bool?> warmUp();

  @async
  GenerateReply generate(GenerateRequest request);
}
