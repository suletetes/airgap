import 'package:shared_preferences/shared_preferences.dart';

/// Stores the private context that is used ONLY by the on-device model.
/// Items are never included in a cloud prompt.
class LocalContextStore {
  static const _key = 'airgap.local_context.v1';
  static final LocalContextStore instance = LocalContextStore._();
  LocalContextStore._();

  List<String> _items = const [];
  List<String> get items => List.unmodifiable(_items);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _items = prefs.getStringList(_key) ?? const [];
  }

  Future<void> add(String value) async {
    final cleaned = value.trim();
    if (cleaned.isEmpty || _items.contains(cleaned)) return;
    _items = [..._items, cleaned];
    await _persist();
  }

  Future<void> remove(String value) async {
    _items = _items.where((item) => item != value).toList(growable: false);
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _items);
  }
}
