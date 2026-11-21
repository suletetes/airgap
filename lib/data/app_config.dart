import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Remote Config keys. Compiled defaults are used if fetch fails (FR-25).
///
/// These must match `remote_config.json` key for key. A drift here changes
/// behaviour between offline and online launches.
class AppConfig {
  static final AppConfig instance = AppConfig._();
  AppConfig._();

  static const defaults = {
    'cloud_model_name': 'gemini-4-hydrogen',
    'on_device_category': 'STABLE',
    'default_mode': 'PREFER_ON_DEVICE',
    'prompt_version': 'v1',
    'deep_check_enabled': 'true',
  };

  Map<String, String> _values = Map<String, String>.unmodifiable(defaults);
  Map<String, String> get values => _values;

  Future<void> initialize() async {
    try {
      final remote = FirebaseRemoteConfig.instance;
      await remote.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 6),
          minimumFetchInterval: const Duration(hours: 12),
        ),
      );
      await remote.setDefaults(defaults);
      await remote.fetchAndActivate();
      _values = Map<String, String>.unmodifiable(
        defaults.map((key, fallback) {
          final fetched = remote.getString(key);
          return MapEntry(key, fetched.isEmpty ? fallback : fetched);
        }),
      );
    } catch (_) {
      // Compiled defaults remain in force by design.
    }
  }

  String get cloudModelName => values['cloud_model_name']!;
  String get onDeviceCategory => values['on_device_category']!;
  String get promptVersion => values['prompt_version']!;
  bool get deepCheckEnabled =>
      (values['deep_check_enabled'] ?? 'true').toLowerCase() == 'true';
}
