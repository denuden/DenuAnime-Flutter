import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart';

/// In-memory response cache settings (MemCacheStore, gone when the app closes).
///
/// Default: [CachePolicy.request] follows Tenrai's own `max-age=600`, so an
/// answer is reused for 10 minutes, then revalidated with its ETag (a cheap
/// 304 when nothing changed). We don't use maxStale for that: the package
/// pushes maxStale forward on every hit, so a screen you keep revisiting
/// would never refresh.
abstract final class ApiCache {
  static const genresTtl = Duration(hours: 24);

  static CacheOptions base(CacheStore store) =>
      CacheOptions(store: store, policy: CachePolicy.request);

  /// Per-request cache options for a datasource call.
  /// [refresh]: pull-to-refresh, always hits the network and stores the
  /// fresh answer. [keepFor]: keep longer than Tenrai says (genres).
  /// The store stays null so the interceptor's own store is used.
  static Options? options({bool refresh = false, Duration? keepFor}) {
    if (!refresh && keepFor == null) return null;
    final CachePolicy policy;
    if (keepFor != null) {
      policy = refresh ? CachePolicy.refreshForceCache : CachePolicy.forceCache;
    } else {
      policy = CachePolicy.refresh;
    }
    return CacheOptions(
      store: null,
      policy: policy,
      maxStale: keepFor,
    ).toOptions();
  }
}

/// Debug only: one short line when an answer came from the cache.
class CacheHitLogInterceptor extends Interceptor {
  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode && response.extra[extraFromNetworkKey] == false) {
      debugPrint('[cache] hit ${response.requestOptions.uri.path}');
    }
    handler.next(response);
  }
}
