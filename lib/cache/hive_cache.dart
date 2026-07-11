import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// Generic Hive-backed offline cache with TTL support and invalidation.
///
/// **Contract:**
/// - [put] stores JSON-serializable data with an optional TTL.
/// - [get] returns cached data if present and not expired.
/// - [invalidate] removes a specific entry.
/// - [invalidateAll] removes entries matching a prefix.
/// - [clear] wipes the entire cache.
class HiveCache {
  Box<String>? _box;
  bool _initialized = false;

  /// Optional test-only override for the Hive initialization path.
  /// When non-null, [initialize] will call `Hive.init(testInitPath)`
  /// instead of `Hive.initFlutter()`, which avoids the platform
  /// channel dependency on `path_provider`.
  @visibleForTesting
  String? testInitPath;

  /// Initializes Hive and opens the cache box.
  Future<void> initialize() async {
    if (_initialized) return;
    if (testInitPath != null) {
      // Test mode: init with a plain directory path, no platform channels.
      Hive.init(testInitPath!);
    } else {
      final appDir = await getApplicationSupportDirectory();
      await Hive.initFlutter(appDir.path);
    }
    _box = await Hive.openBox<String>('mbk_cache');
    _initialized = true;
  }

  /// Stores JSON-serializable data with an optional TTL.
  Future<void> put(
    String key,
    dynamic data, {
    Duration ttl = const Duration(hours: 24),
  }) async {
    await _ensureInit();
    final payload = jsonEncode({
      'expiresAt': DateTime.now().add(ttl).millisecondsSinceEpoch,
      'data': data,
    });
    await _box!.put(key, payload);
  }

  /// Retrieves cached data if present and not expired.
  /// Returns `null` if the key doesn't exist or has expired.
  dynamic get(String key) {
    if (!_initialized || _box == null) return null;
    final raw = _box!.get(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final expiresAt = decoded['expiresAt'] as int;
      if (DateTime.now().millisecondsSinceEpoch > expiresAt) {
        _box!.delete(key);
        return null;
      }
      return decoded['data'];
    } catch (_) {
      _box!.delete(key);
      return null;
    }
  }

  /// Removes a specific cache entry.
  Future<void> invalidate(String key) async {
    await _ensureInit();
    await _box!.delete(key);
  }

  /// Removes a specific cache entry. Alias for invalidate() for test compatibility.
  Future<void> delete(String key) => invalidate(key);

  /// Removes all cache entries whose key starts with [prefix].
  Future<void> invalidateAll(String prefix) async {
    await _ensureInit();
    final keysToDelete = _box!.keys
        .where((k) => (k as String).startsWith(prefix))
        .toList();
    for (final key in keysToDelete) {
      await _box!.delete(key);
    }
  }

  /// Removes multiple cache entries at once.
  Future<void> invalidateMany(List<String> keys) async {
    await _ensureInit();
    for (final key in keys) {
      await _box!.delete(key);
    }
  }

  /// Clears all cached entries.
  Future<void> clear() async {
    await _ensureInit();
    await _box!.clear();
  }

  /// Whether a key exists and is not expired.
  bool contains(String key) {
    return get(key) != null;
  }

  Future<void> _ensureInit() async {
    if (!_initialized) await initialize();
  }
}
