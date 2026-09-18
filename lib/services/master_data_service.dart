import 'dart:async';

import 'package:logging/logging.dart';
import 'package:report_tares/models/master_item.dart';
import 'package:report_tares/services/master_data_cache_service.dart';
import 'package:report_tares/services/supabase_service.dart';

class MasterDataService {
  static final _logger = Logger('MasterDataService');
  static const String _tableName = 'master_items';
  static const int _pageSize = 1000;
  static const Duration _memoryCacheValidity = Duration(hours: 1);

  static List<MasterItem> _cachedItems = [];
  static DateTime? _lastFetchTime;
  static Future<List<MasterItem>>? _inFlightFetch;
  static Future<void>? _hydrateFuture;

  static List<MasterItem> get cachedItems =>
      List<MasterItem>.unmodifiable(_cachedItems);

  static bool get hasCachedItems => _cachedItems.isNotEmpty;

  /// Warm memory/disk cache, then refresh from Supabase if needed.
  /// Safe to call after login; does not throw to the UI.
  static Future<void> prefetch() async {
    try {
      await hydrateFromDisk();
      if (_cachedItems.isEmpty || !isMemoryCacheValid()) {
        await fetchMasterItems();
      }
    } catch (e) {
      _logger.warning('Prefetch master items failed: $e');
    }
  }

  /// Yields local cache first, then a fresh Supabase list when a refresh runs.
  static Stream<List<MasterItem>> watchItems(
      {bool forceRefresh = false}) async* {
    if (!forceRefresh) {
      await hydrateFromDisk();
      if (_cachedItems.isNotEmpty) {
        yield cachedItems;
      }
    }

    if (forceRefresh || _cachedItems.isEmpty || !isMemoryCacheValid()) {
      yield await fetchMasterItems();
    }
  }

  /// Fetch all master items from Supabase using paged requests.
  static Future<List<MasterItem>> fetchMasterItems() async {
    final inFlight = _inFlightFetch;
    if (inFlight != null) {
      return inFlight;
    }

    final fetch = _fetchAllPages();
    _inFlightFetch = fetch;
    try {
      return await fetch;
    } finally {
      if (identical(_inFlightFetch, fetch)) {
        _inFlightFetch = null;
      }
    }
  }

  /// Get cached items if still valid, otherwise fetch from Supabase.
  static Future<List<MasterItem>> getMasterItems(
      {bool forceRefresh = false}) async {
    if (!forceRefresh) {
      await hydrateFromDisk();
      if (_cachedItems.isNotEmpty && isMemoryCacheValid()) {
        _logger.info('Using cached master items (${_cachedItems.length} items)');
        return cachedItems;
      }
      if (_cachedItems.isNotEmpty) {
        unawaited(fetchMasterItems());
        return cachedItems;
      }
    }

    return fetchMasterItems();
  }

  static Future<void> hydrateFromDisk() async {
    if (_cachedItems.isNotEmpty) return;
    final existing = _hydrateFuture;
    if (existing != null) {
      await existing;
      return;
    }

    final future = _hydrateFromDisk();
    _hydrateFuture = future;
    try {
      await future;
    } finally {
      if (identical(_hydrateFuture, future)) {
        _hydrateFuture = null;
      }
    }
  }

  static Future<void> _hydrateFromDisk() async {
    final diskItems = await MasterDataCacheService.loadFromCache();
    if (diskItems.isEmpty || _cachedItems.isNotEmpty) return;

    _cachedItems = diskItems;
    _lastFetchTime = await MasterDataCacheService.lastCacheTime();
    _logger.info('Hydrated ${_cachedItems.length} master items from disk cache');
  }

  static Future<List<MasterItem>> _fetchAllPages() async {
    try {
      _logger.info('Fetching master items from Supabase...');

      if (!SupabaseService.isInitialized) {
        _logger.warning('Supabase not initialized, returning cached list');
        return cachedItems;
      }

      final items = <MasterItem>[];
      var from = 0;

      // First try without is_active filter for debugging
      _logger.info('Trying query without is_active filter first...');
      try {
        final testResponse = await SupabaseService.client
            .from(_tableName)
            .select('count')
            .limit(1);
        _logger.info('Total count in table: $testResponse');
      } catch (e) {
        _logger.warning('Count query failed: $e');
      }

      while (true) {
        final to = from + _pageSize - 1;
        final response = await SupabaseService.client
            .from(_tableName)
            .select()
            .order('code')
            .range(from, to);

        final page = (response as List)
            .map((item) => MasterItem.fromJson(item as Map<String, dynamic>))
            .toList();
        items.addAll(page);
        _logger.info(
            'Fetched master items page ${from ~/ _pageSize + 1} (${page.length} rows, total ${items.length})');

        if (page.length < _pageSize) break;
        from += _pageSize;
      }

      _cachedItems = items;
      _lastFetchTime = DateTime.now();
      await MasterDataCacheService.saveToCache(items);

      _logger.info('Successfully fetched ${items.length} master items');
      return cachedItems;
    } catch (e) {
      _logger.severe('Error fetching master items: $e');
      if (_cachedItems.isNotEmpty) {
        _logger.info('Returning cached items (${_cachedItems.length} items)');
        return cachedItems;
      }
      await hydrateFromDisk();
      if (_cachedItems.isNotEmpty) return cachedItems;
      rethrow;
    }
  }

  /// Search master items by query
  static List<MasterItem> searchMasterItems(String query) {
    if (query.isEmpty) {
      return cachedItems;
    }

    return _cachedItems.where((item) => item.matchesQuery(query)).toList();
  }

  /// Get item by code
  static MasterItem? getItemByCode(String code) {
    try {
      return _cachedItems.firstWhere(
        (item) => item.code.toLowerCase() == code.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Get items by category
  static List<MasterItem> getItemsByCategory(String category) {
    return _cachedItems
        .where((item) => item.category?.toLowerCase() == category.toLowerCase())
        .toList();
  }

  /// Clear cache
  static Future<void> clearCache() async {
    _logger.info('Clearing master items cache');
    _cachedItems = [];
    _lastFetchTime = null;
    await MasterDataCacheService.clearCache();
  }

  /// Check if in-memory cache is valid
  static bool isMemoryCacheValid() {
    return _cachedItems.isNotEmpty &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _memoryCacheValidity;
  }

  /// Check if cache is valid
  static bool isCacheValid() => isMemoryCacheValid();

  /// Get cache statistics
  static Map<String, dynamic> getCacheStats() {
    return {
      'itemCount': _cachedItems.length,
      'lastFetchTime': _lastFetchTime?.toIso8601String(),
      'isCacheValid': isMemoryCacheValid(),
      'cacheAge': _lastFetchTime != null
          ? DateTime.now().difference(_lastFetchTime!).inMinutes
          : null,
    };
  }
}
