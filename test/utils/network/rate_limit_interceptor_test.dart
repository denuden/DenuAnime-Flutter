import 'package:denuanime/utils/core/network/rate_limit_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_adapter.dart';

void main() {
  late FakeClock clock;
  late List<DateTime> startedAt;

  Dio buildDio({int perSecond = 3, int perMinute = 100}) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    dio.interceptors.add(
      RateLimitInterceptor(
        perSecond: perSecond,
        perMinute: perMinute,
        now: () => clock.now,
        sleep: clock.sleep,
      ),
    );
    // right after the limiter: the adapter is reached a few steps later, when
    // the fake clock may have moved on
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          startedAt.add(clock.now);
          handler.next(options);
        },
      ),
    );
    dio.httpClientAdapter = FakeAdapter((options, i) async {
      return jsonBody({'ok': i});
    });
    return dio;
  }

  setUp(() {
    clock = FakeClock();
    startedAt = [];
  });

  test('NET-1 at most 3 requests start in one second, the rest wait', () async {
    final dio = buildDio();
    await Future.wait([for (var i = 0; i < 5; i++) dio.get<dynamic>('/a$i')]);

    final t0 = startedAt.first;
    final offsets = startedAt.map((t) => t.difference(t0)).toList();
    expect(offsets.take(3), everyElement(Duration.zero));
    expect(offsets.skip(3), everyElement(const Duration(seconds: 1)));
  });

  test('NET-1 no 1-second window ever holds more than 3 starts', () async {
    final dio = buildDio();
    await Future.wait([for (var i = 0; i < 10; i++) dio.get<dynamic>('/b$i')]);

    for (final t in startedAt) {
      final inWindow = startedAt
          .where(
            (s) =>
                !s.isBefore(t) && s.difference(t) < const Duration(seconds: 1),
          )
          .length;
      expect(inWindow, lessThanOrEqualTo(3));
    }
  });

  test(
    'NET-1 the minute cap holds requests until the oldest is a minute old',
    () async {
      final dio = buildDio(perSecond: 100, perMinute: 4);
      await Future.wait([for (var i = 0; i < 6; i++) dio.get<dynamic>('/c$i')]);

      final t0 = startedAt.first;
      expect(
        startedAt.take(4).map((t) => t.difference(t0)),
        everyElement(Duration.zero),
      );
      expect(
        startedAt.skip(4).map((t) => t.difference(t0)),
        everyElement(const Duration(minutes: 1)),
      );
    },
  );

  test('NET-1 requests go out in the order they were made', () async {
    final dio = buildDio();
    final paths = <String>[];
    dio.httpClientAdapter = FakeAdapter((options, i) async {
      paths.add(options.path);
      return jsonBody({});
    });
    await Future.wait([for (var i = 0; i < 7; i++) dio.get<dynamic>('/o$i')]);
    expect(paths, [for (var i = 0; i < 7; i++) '/o$i']);
  });
}
