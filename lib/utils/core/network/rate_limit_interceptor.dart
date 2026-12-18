import 'dart:collection';

import 'package:dio/dio.dart';

/// Rate limit for the Tenrai API (its cap: 4 requests/second, 120/minute).
///
/// How it works:
/// - Every request passes through this one interceptor, so the timing lives
///   here instead of in the screens. Screens just call their cubits; nothing
///   in the UI waits or delays on its own.
/// - It lets at most 3 requests start per second. Anything extra is queued
///   on a timer and goes out when a slot frees up.
/// - 3 per second alone would allow 3 x 60 = 180 per minute, over Tenrai's
///   120. So there's also a cap of 100 per 60 seconds, which keeps us safe.
/// - 3 and 100 sit under Tenrai's 4 and 120 on purpose: clocks don't line up
///   exactly, and phones on the same Wi-Fi share the budget.
///
/// [QueuedInterceptor] runs onRequest for one request at a time, so the line
/// needs no lock of our own. [now] and [sleep] are swappable for tests.
class RateLimitInterceptor extends QueuedInterceptor {
  RateLimitInterceptor({
    this.perSecond = 3,
    this.perMinute = 100,
    DateTime Function()? now,
    Future<void> Function(Duration)? sleep,
  }) : _now = now ?? DateTime.now,
       _sleep = sleep ?? ((d) => Future<void>.delayed(d));

  final int perSecond;
  final int perMinute;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _sleep;

  // When each recent request started (oldest first), kept for 60 s.
  final Queue<DateTime> _starts = Queue();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    while (true) {
      final now = _now();
      // forget starts older than a minute
      while (_starts.isNotEmpty &&
          now.difference(_starts.first) >= const Duration(minutes: 1)) {
        _starts.removeFirst();
      }
      final wait = _waitTime(now);
      if (wait <= Duration.zero) break;
      await _sleep(wait); // sleep until a slot frees up
    }
    _starts.addLast(_now());
    handler.next(options); // the request really leaves for Tenrai here
  }

  Duration _waitTime(DateTime now) {
    // minute budget used up: wait until the oldest start is a minute old
    if (_starts.length >= perMinute) {
      return const Duration(minutes: 1) - now.difference(_starts.first);
    }
    // if the Nth-newest start was under 1 s ago, N already went this second
    if (_starts.length >= perSecond) {
      final nth = _starts.elementAt(_starts.length - perSecond);
      final age = now.difference(nth);
      if (age < const Duration(seconds: 1)) {
        return const Duration(seconds: 1) - age;
      }
    }
    return Duration.zero;
  }
}
