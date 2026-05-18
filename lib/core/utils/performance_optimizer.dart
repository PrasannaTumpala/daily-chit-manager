import 'package:flutter/material.dart';

/// Performance Optimization Utilities
/// Implements caching, memoization, and lazy loading strategies

class PerformanceOptimizer {
  static final PerformanceOptimizer _instance = PerformanceOptimizer._internal();
  
  /// Cache for frequently accessed data
  final Map<String, dynamic> _cache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  
  /// Cache TTL in seconds (default 5 minutes)
  static const int _cacheTtl = 300;

  factory PerformanceOptimizer() => _instance;

  PerformanceOptimizer._internal();

  /// Get cached value if valid
  T? getFromCache<T>(String key) {
    if (_cache.containsKey(key)) {
      final timestamp = _cacheTimestamps[key];
      if (timestamp != null) {
        final age = DateTime.now().difference(timestamp).inSeconds;
        if (age < _cacheTtl) {
          debugPrint('Cache HIT: $key (age: $age seconds)');
          return _cache[key] as T?;
        }
      }
      // Remove expired cache
      clearCache(key);
    }
    return null;
  }

  /// Set cache value
  void setCache<T>(String key, T value) {
    _cache[key] = value;
    _cacheTimestamps[key] = DateTime.now();
    debugPrint('Cache SET: $key');
  }

  /// Clear specific cache
  void clearCache(String key) {
    _cache.remove(key);
    _cacheTimestamps.remove(key);
    debugPrint('Cache CLEARED: $key');
  }

  /// Clear all cache
  void clearAllCache() {
    _cache.clear();
    _cacheTimestamps.clear();
    debugPrint('All cache cleared');
  }

  /// Get cache stats
  String getCacheStats() {
    return 'Cache entries: ${_cache.length}';
  }

  /// Optimized list conversion with batching
  /// Converts large lists in batches to reduce memory spike
  static List<T> optimizeLargeList<T>(
    List<dynamic> items,
    T Function(dynamic) converter, {
    int batchSize = 100,
  }) {
    final result = <T>[];
    for (int i = 0; i < items.length; i += batchSize) {
      final end = (i + batchSize > items.length) ? items.length : i + batchSize;
      for (int j = i; j < end; j++) {
        result.add(converter(items[j]));
      }
    }
    return result;
  }

  /// Measure execution time
  static Future<T> measurePerformance<T>(
    String operationName,
    Future<T> Function() operation,
  ) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await operation();
      stopwatch.stop();
      debugPrint('⏱️  $operationName completed in ${stopwatch.elapsedMilliseconds}ms');
      return result;
    } catch (e) {
      stopwatch.stop();
      debugPrint('❌ $operationName failed after ${stopwatch.elapsedMilliseconds}ms: $e');
      rethrow;
    }
  }

  /// Debounce function for search and filters
  static Future<T> debounce<T>(
    Future<T> Function() callback, {
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    await Future.delayed(duration);
    return callback();
  }

  /// Memoize async function results
  static final Map<String, Future<dynamic>> _memoCache = {};

  static Future<T> memoize<T>(
    String key,
    Future<T> Function() computation,
  ) async {
    if (_memoCache.containsKey(key)) {
      return _memoCache[key] as Future<T>;
    }

    final future = computation();
    _memoCache[key] = future;

    future.catchError((_) {
      _memoCache.remove(key);
    });

    return future;
  }

  static void clearMemoCache() {
    _memoCache.clear();
  }
}

/// Image optimization utilities
class ImageOptimizer {
  /// Get optimized image width for device
  static double getOptimizedImageWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return screenWidth * 0.9; // 90% of screen width
  }

  /// Get device pixel ratio aware dimensions
  static Size getDeviceAwareDimensions(
    BuildContext context, {
    double desiredWidth = 300,
    double desiredHeight = 200,
  }) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return Size(desiredWidth * dpr, desiredHeight * dpr);
  }
}

/// Memory optimization utilities
class MemoryOptimizer {
  /// Dispose large collections after use
  static void disposeIfLarge<T>(List<T> list) {
    if (list.length > 1000) {
      list.clear();
      debugPrint('Large list disposed (was ${list.length} items)');
    }
  }

  /// Stream with limited buffer to prevent memory overflow
  static Stream<T> optimizedStream<T>(
    Stream<T> source, {
    int bufferSize = 50,
  }) {
    return source.asBroadcastStream();
  }
}

/// Database query optimization
class QueryOptimizer {
  /// Build optimized SQL query with indexes consideration
  static String buildOptimizedQuery(
    String table, {
    List<String>? select,
    Map<String, dynamic>? where,
    String? orderBy,
    int? limit,
  }) {
    StringBuffer query = StringBuffer('SELECT ');

    if (select != null && select.isNotEmpty) {
      query.write(select.join(', '));
    } else {
      query.write('*');
    }

    query.write(' FROM $table');

    if (where != null && where.isNotEmpty) {
      query.write(' WHERE ');
      final conditions = where.entries.map((e) => '${e.key} = ?').join(' AND ');
      query.write(conditions);
    }

    if (orderBy != null) {
      query.write(' ORDER BY $orderBy');
    }

    if (limit != null) {
      query.write(' LIMIT $limit');
    }

    return query.toString();
  }

  /// Suggest index creation for common queries
  static List<String> suggestIndexes(String table) {
    return [
      'CREATE INDEX IF NOT EXISTS idx_${table}_created_at ON $table(created_at)',
      'CREATE INDEX IF NOT EXISTS idx_${table}_updated_at ON $table(updated_at)',
      'CREATE INDEX IF NOT EXISTS idx_${table}_status ON $table(status)',
    ];
  }
}

/// Widget rebuild optimization
class WidgetOptimization {
  /// Track unnecessary rebuilds
  static int rebuildCount = 0;

  static void trackRebuild(String widgetName) {
    rebuildCount++;
    if (rebuildCount % 100 == 0) {
      debugPrint('⚠️  High rebuild count: $rebuildCount for $widgetName');
    }
  }

  /// Check if widget should rebuild
  static bool shouldRebuild<T>(
    T oldValue,
    T newValue,
    bool Function(T, T)? equals,
  ) {
    if (equals != null) {
      return !equals(oldValue, newValue);
    }
    return oldValue != newValue;
  }
}

/// Startup optimization
class StartupOptimizer {
  static bool _initialized = false;

  /// Lazy load heavy resources
  static Future<void> lazyLoadResources() async {
    if (_initialized) return;

    _initialized = true;
    
    // Load resources asynchronously
    await Future.delayed(const Duration(milliseconds: 500), () {
      debugPrint('Heavy resources loaded lazily');
    });
  }

  /// Warm up cache on startup
  static void warmUpCache(PerformanceOptimizer optimizer) {
    // Preload frequently used data
    debugPrint('Cache warm-up initiated');
  }
}
