import 'dart:io';

import 'package:denuanime/utils/core/network/dedupe_interceptor.dart';
import 'package:dio/dio.dart';

/// Retries a request that Tenrai answered with 429 (too many requests).
/// Waits the server's Retry-After (1 s if missing), at most [maxRetries]
/// times. A Retry-After over [maxWait] isn't waited for: the 429 goes
/// straight to the screen, which shows "Too many requests right now".
/// The retry goes back through the rate limiter, so it can't cause a burst.
class Retry429Interceptor extends Interceptor {
  Retry429Interceptor(
    this.dio, {
    this.maxRetries = 2,
    this.maxWait = const Duration(seconds: 10),
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? ((d) => Future<void>.delayed(d));

  static const attemptKey = 'retry429Attempt';

  final Dio dio;
  final int maxRetries;
  final Duration maxWait;
  final Future<void> Function(Duration) _sleep;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final attempt = (request.extra[attemptKey] as int?) ?? 0;
    if (err.response?.statusCode != 429 || attempt >= maxRetries) {
      return handler.next(err);
    }

    final wait = retryAfter(err.response?.headers.value('retry-after'));
    if (wait > maxWait) return handler.next(err);
    await _sleep(wait);

    try {
      final retried = await dio.fetch<dynamic>(
        request.copyWith(
          extra: {
            ...request.extra,
            attemptKey: attempt + 1,
            // the original still holds the in-flight slot; don't wait on it
            DedupeInterceptor.skipKey: true,
          },
        ),
      );
      handler.resolve(retried);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Reads Retry-After as seconds ("2") or an HTTP date; 1 s if missing/bad.
  static Duration retryAfter(String? value, {DateTime? now}) {
    if (value == null) return const Duration(seconds: 1);
    final seconds = int.tryParse(value.trim());
    if (seconds != null) return Duration(seconds: seconds < 0 ? 0 : seconds);
    try {
      final at = HttpDate.parse(value);
      final wait = at.difference(now ?? DateTime.now().toUtc());
      return wait.isNegative ? Duration.zero : wait;
    } on FormatException {
      return const Duration(seconds: 1);
    }
  }
}
