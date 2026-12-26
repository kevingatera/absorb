import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/memory_files.dart';

/// Large values kept one file each instead of in SharedPreferences. Android
/// rewrites and fsyncs the whole preferences file on every save, so a few
/// megabytes of caches there turned each 5 s progress save into a multi-MB
/// write. Keys are full SharedPreferences keys, account scope included.
class BlobStore {
  BlobStore._();

  // What each key holds, as last read or written; null means removed. Writes
  // land here at once, like SharedPreferences, so a read never sees an older
  // value than the last write.
  static final Map<String, String?> _cache = {};
  static final Map<String, Future<void>> _writes = {};
  static Future<Directory>? _folder;

  @visibleForTesting
  static Future<Directory> Function() openFolder = () async {
    final dir = Directory('${(await appSupportFolder()).path}/blobs');
    await dir.create(recursive: true);
    return dir;
  };

  @visibleForTesting
  static void resetForTesting() {
    _cache.clear();
    _writes.clear();
    _folder = null;
  }

  static Future<File> _file(String key) async {
    final Directory dir;
    try {
      dir = await (_folder ??= openFolder());
    } catch (_) {
      _folder = null; // let the next call try again
      rethrow;
    }
    return File('${dir.path}/${Uri.encodeComponent(key)}');
  }

  static Future<String?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) return _prefsValue(prefs, key);
    if (_cache.containsKey(key)) return _cache[key];
    try {
      final file = await _file(key);
      if (await file.exists()) {
        final value = await file.readAsString();
        return _cache.putIfAbsent(key, () => value);
      }
    } catch (e) {
      // Prefs keeps a value until its file is written, so it is still there.
      debugPrint('[BlobStore] Could not read $key: $e');
      return _prefsValue(prefs, key);
    }
    // A write that landed while the file was checked is newer than prefs.
    if (_cache.containsKey(key)) return _cache[key];
    final old = _prefsValue(prefs, key);
    if (old == null) return _cache[key] = null;
    try {
      await write(key, old);
    } catch (e) {
      // A full disk, say: the value stays in prefs and moves on a later write.
      debugPrint('[BlobStore] Could not move $key out of prefs yet: $e');
    }
    return old;
  }

  /// List values (playback history, the absorbing cache) were stored as
  /// string lists; here they become one JSON array.
  static String? _prefsValue(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    if (value is String) return value;
    if (value is List) return jsonEncode(value);
    return null;
  }

  static Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      await prefs.setString(key, value);
      return;
    }
    _cache[key] = value;
    await _flush(key);
    // Only once the file is on disk: the file wins from here on, and an old
    // copy left in prefs would be dead weight in every save.
    if (prefs.containsKey(key)) await prefs.remove(key);
  }

  static Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    // Each prefs remove rewrites the whole file, present or not.
    if (prefs.containsKey(key)) await prefs.remove(key);
    if (kIsWeb) return;
    _cache[key] = null;
    await _flush(key);
  }

  /// Writes the key's current value after any earlier write of it finishes,
  /// so files land in call order. Written whole to a temp file, then renamed
  /// over the old one, so a crash mid-write keeps the previous version.
  static Future<void> _flush(String key) {
    // An earlier failed write (disk full) must not block every later one.
    final previous = (_writes[key] ?? Future.value()).catchError((Object _) {});
    final next = previous.then((_) async {
      final file = await _file(key);
      final value = _cache[key];
      if (value == null) {
        if (await file.exists()) await file.delete();
        return;
      }
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(value, flush: true);
      await temp.rename(file.path);
    });
    _writes[key] = next;
    return next;
  }

  /// Every stored key starting with [prefix], moved or not.
  static Future<List<String>> keys(String prefix) async {
    final prefs = await SharedPreferences.getInstance();
    final out = prefs.getKeys().where((k) => k.startsWith(prefix)).toSet();
    if (kIsWeb) return out.toList();
    final dir = await (_folder ??= openFolder());
    await for (final entity in dir.list()) {
      final name = entity.uri.pathSegments.last;
      if (name.endsWith('.tmp')) continue;
      final key = Uri.decodeComponent(name);
      if (key.startsWith(prefix)) out.add(key);
    }
    for (final entry in _cache.entries) {
      if (!entry.key.startsWith(prefix)) continue;
      if (entry.value == null) {
        out.remove(entry.key);
      } else {
        out.add(entry.key);
      }
    }
    return out.toList();
  }

  /// Moves the per-book caches out of SharedPreferences in one go at startup,
  /// so the first progress save after an upgrade is already small.
  static Future<void> migrateCaches() async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      // Nothing reads the older seed caches since v4; ~90 KB each in every save.
      if (_isKey(key, 'cover_accent_seeds_v1') ||
          _isKey(key, 'cover_accent_seeds_v2') ||
          _isKey(key, 'cover_accent_seeds_v3')) {
        await prefs.remove(key);
        continue;
      }
      final value = prefs.get(key);
      // playback_history_advanced is a bool setting sharing the prefix.
      final history = value is List && _hasTail(key, 'playback_history_');
      final session = value is String && _hasTail(key, 'session_cache_');
      // The rest move on first read anyway; moving them now keeps the very
      // first progress saves small and the size check below quiet.
      final single = _singleKeys.any((name) => _isKey(key, name));
      if (history || session || single) await read(key);
    }
    // v3 seeds already moved to files by the last build are dead too.
    for (final key in await keys('')) {
      if (_isKey(key, 'cover_accent_seeds_v3')) await remove(key);
    }
    final big = oversizedPrefs(prefs);
    if (big.isNotEmpty) {
      debugPrint('[BlobStore] Prefs keys over 16 KB, slowing every save: $big');
      assert(false, 'Move these prefs keys to BlobStore: $big');
    }
  }

  /// Keys big enough that keeping them in prefs taxes every small save.
  static List<String> oversizedPrefs(SharedPreferences prefs) {
    final out = <String>[];
    for (final key in prefs.getKeys()) {
      if ((_prefsValue(prefs, key)?.length ?? 0) > 16 * 1024) out.add(key);
    }
    return out;
  }

  // Scope keys can hold a ':' (a server port), so match after any ':'.
  static bool _hasTail(String key, String tail) =>
      key.startsWith(tail) || key.contains(':$tail');

  static bool _isKey(String key, String name) => key == name || key.endsWith(':$name');

  static const _singleKeys = [
    'downloads', 'kept_ebooks', 'cached_stats', 'cover_accent_seeds_v4', 'absorbing_item_cache_v2',
    'server_positions', 'settingsSyncHistory',
  ];

  /// A server address change renames every scoped key; files follow, or the
  /// account's caches would sit under a scope nothing reads.
  static Future<void> moveScope(String oldPrefix, String newPrefix) async {
    for (final key in await keys(oldPrefix)) {
      final newKey = '$newPrefix${key.substring(oldPrefix.length)}';
      final value = await read(key);
      if (value != null && await read(newKey) == null) {
        await write(newKey, value);
      }
      await remove(key);
    }
  }
}
