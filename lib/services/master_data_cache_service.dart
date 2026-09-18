import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:report_tares/models/master_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MasterDataCacheService {
  static final _logger = Logger('MasterDataCacheService');
  static const String _cacheKey = 'master_items_cache';
  static const String _cacheTimeKey = 'master_items_cache_time';
  static const String _fileName = 'master_items_cache.json';
  static const Duration cacheValidity = Duration(hours: 24);

  /// Save master items to local cache
  static Future<void> saveToCache(List<MasterItem> items) async {
    try {
      _logger.info('Saving ${items.length} master items to local cache...');
      final payload = jsonEncode({
        'saved_at': DateTime.now().toIso8601String(),
        'items': items.map((item) => item.toJson()).toList(),
      });

      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, payload);
        await prefs.setString(_cacheTimeKey, DateTime.now().toIso8601String());
      } else {
        final file = await _cacheFile();
        await file.writeAsString(payload, flush: true);
      }

      _logger.info('Successfully saved to local cache');
    } catch (e) {
      _logger.severe('Error saving to cache: $e');
    }
  }

  /// Load master items from local cache
  static Future<List<MasterItem>> loadFromCache() async {
    try {
      _logger.info('Loading master items from local cache...');
      final parsed = await _readPayload();
      if (parsed == null) {
        _logger.warning('No cached data found');
        return [];
      }

      final cacheTime = parsed.savedAt;
      if (cacheTime != null &&
          DateTime.now().difference(cacheTime) > cacheValidity) {
        _logger.warning(
            'Cache expired (${DateTime.now().difference(cacheTime).inHours} hours old)');
        await clearCache();
        return [];
      }

      _logger.info('Successfully loaded ${parsed.items.length} items from cache');
      return parsed.items;
    } catch (e) {
      _logger.severe('Error loading from cache: $e');
      return [];
    }
  }

  static Future<DateTime?> lastCacheTime() async {
    try {
      final parsed = await _readPayload();
      return parsed?.savedAt;
    } catch (e) {
      _logger.warning('Error reading cache time: $e');
      return null;
    }
  }

  /// Clear local cache
  static Future<void> clearCache() async {
    try {
      _logger.info('Clearing local cache...');
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_cacheKey);
        await prefs.remove(_cacheTimeKey);
      } else {
        final file = await _cacheFile();
        if (await file.exists()) {
          await file.delete();
        }
      }
      _logger.info('Local cache cleared');
    } catch (e) {
      _logger.severe('Error clearing cache: $e');
    }
  }

  /// Check if cache exists and is valid
  static Future<bool> isCacheValid() async {
    final cacheTime = await lastCacheTime();
    if (cacheTime == null) return false;
    return DateTime.now().difference(cacheTime) < cacheValidity;
  }

  /// Get cache statistics
  static Future<Map<String, dynamic>> getCacheStats() async {
    try {
      final parsed = await _readPayload();
      final cacheTime = parsed?.savedAt;
      return {
        'itemCount': parsed?.items.length ?? 0,
        'cacheTime': cacheTime?.toIso8601String(),
        'cacheAgeMinutes': cacheTime != null
            ? DateTime.now().difference(cacheTime).inMinutes.toString()
            : null,
        'isValid': await isCacheValid(),
      };
    } catch (e) {
      _logger.severe('Error getting cache stats: $e');
      return {
        'itemCount': 0,
        'cacheTime': null,
        'cacheAgeMinutes': null,
        'isValid': false,
      };
    }
  }

  static Future<io.File> _cacheFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return io.File('${dir.path}/$_fileName');
  }

  static Future<_CachePayload?> _readPayload() async {
    String? raw;
    String? legacyTime;

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(_cacheKey);
      legacyTime = prefs.getString(_cacheTimeKey);
    } else {
      final file = await _cacheFile();
      if (await file.exists()) {
        raw = await file.readAsString();
      } else {
        // Migrate older SharedPreferences cache if present.
        final prefs = await SharedPreferences.getInstance();
        raw = prefs.getString(_cacheKey);
        legacyTime = prefs.getString(_cacheTimeKey);
        if (raw != null) {
          await file.writeAsString(raw, flush: true);
          await prefs.remove(_cacheKey);
          await prefs.remove(_cacheTimeKey);
        }
      }
    }

    if (raw == null || raw.isEmpty) return null;

    final decoded = jsonDecode(raw);
    if (decoded is List) {
      final items = decoded
          .map((item) => MasterItem.fromJson(item as Map<String, dynamic>))
          .toList();
      return _CachePayload(
        items: items,
        savedAt: legacyTime != null ? DateTime.tryParse(legacyTime) : null,
      );
    }

    if (decoded is Map<String, dynamic>) {
      final itemsList = decoded['items'] as List<dynamic>? ?? const [];
      final items = itemsList
          .map((item) => MasterItem.fromJson(item as Map<String, dynamic>))
          .toList();
      return _CachePayload(
        items: items,
        savedAt: decoded['saved_at'] != null
            ? DateTime.tryParse(decoded['saved_at'].toString())
            : (legacyTime != null ? DateTime.tryParse(legacyTime) : null),
      );
    }

    return null;
  }
}

class _CachePayload {
  final List<MasterItem> items;
  final DateTime? savedAt;

  _CachePayload({required this.items, this.savedAt});
}
