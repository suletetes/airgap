import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

/// Stores the private context that is used ONLY by the on-device model.
/// Items are never included in a cloud prompt.
class LocalContextStore {
  static const _key = 'airgap.local_context.v1';
  static final LocalContextStore instance = LocalContextStore._();
  LocalContextStore._();

  List<String> _items = const [];
  List<String> get items => List.unmodifiable(_items);

  // Serialises all reads and writes so two rapid adds cannot overwrite each
  // other through the await inside _persist.
  Future<void> _writeChain = Future<void>.value();

  Future<void> load() => _enqueue(() async {
    final prefs = await SharedPreferences.getInstance();
    _items = prefs.getStringList(_key) ?? const [];
  });

  Future<void> add(String value) => _enqueue(() async {
    final cleaned = value.trim();
    if (cleaned.isEmpty || _items.contains(cleaned)) return;
    final next = List<String>.unmodifiable([..._items, cleaned]);
    // Persist first: a failed write must not leave a phantom item in memory.
    await _persist(next);
    _items = next;
  });

  Future<void> remove(String value) => _enqueue(() async {
    final next = List<String>.unmodifiable(
      _items.where((item) => item != value),
    );
    await _persist(next);
    _items = next;
  });

  Future<void> _enqueue(Future<void> Function() action) async {
    final previous = _writeChain;
    final next = Completer<void>();
    _writeChain = next.future;
    try {
      await previous;
    } catch (_) {
      // An earlier failure must not block later operations.
    }
    try {
      await action();
    } finally {
      next.complete();
    }
  }

  Future<void> _persist(List<String> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, items);
  }
}
