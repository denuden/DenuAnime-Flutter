import 'package:denuanime/utils/core/network/api_cache.dart';
import 'package:denuanime/utils/core/network/dedupe_interceptor.dart';
import 'package:denuanime/utils/core/network/json_only_interceptor.dart';
import 'package:denuanime/utils/core/network/rate_limit_interceptor.dart';
import 'package:denuanime/utils/core/network/retry_429_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

class ApiClient {
  /// The app's one Dio for Tenrai. [adapter], [store] and [sleep] are for tests.
  static Dio create({
    HttpClientAdapter? adapter,
    CacheStore? store,
    Future<void> Function(Duration)? sleep,
  }) {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: "https://api.tenrai.org/v1",
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        responseType: ResponseType.json,
        // 304 (not modified) comes back as a normal response so the cache
        // turns it into the stored body before anyone else sees it
        validateStatus: (s) => s != null && (s >= 200 && s < 300 || s == 304),
      ),
    );
    if (adapter != null) dio.httpClientAdapter = adapter;

    // Order matters: Dio runs request, response and error interceptors in
    // this same order. Cache hits and merged duplicates return before the
    // rate limiter, so they never use the request budget. The 429 retry is
    // first so it sees the error before duplicates waiting on it do.
    dio.interceptors.addAll([
      Retry429Interceptor(dio, sleep: sleep),
      JsonOnlyInterceptor(),
      DioCacheInterceptor(options: ApiCache.base(store ?? MemCacheStore())),
      DedupeInterceptor(),
      RateLimitInterceptor(sleep: sleep),
      CacheHitLogInterceptor(),
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
        responseBody: true,
        responseHeader: true,
        error: true,
        compact: true,
        maxWidth: 90,
        enabled: kDebugMode,
        filter: (options, args) {
          if (options.path.contains('sss')) {
            return true;
          }
          return false;
        },
      ),
    ]);
    return dio;
  }
}
