import 'package:denuanime/utils/core/network/retry_429_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_adapter.dart';

void main() {
  late FakeClock clock;

  Dio buildDio(Future<ResponseBody> Function(RequestOptions, int) respond) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    dio.interceptors.add(Retry429Interceptor(dio, sleep: clock.sleep));
    dio.httpClientAdapter = FakeAdapter(respond);
    return dio;
  }

  ResponseBody tooMany([String? retryAfter]) => jsonBody(
    {'error': 'rate limited'},
    status: 429,
    headers: {
      if (retryAfter != null) 'retry-after': [retryAfter],
    },
  );

  setUp(() => clock = FakeClock());

  test('NET-3 a 429 is retried after Retry-After and then succeeds', () async {
    final dio = buildDio(
      (o, i) async => i == 0 ? tooMany('2') : jsonBody({'ok': true}),
    );
    final res = await dio.get<Map<String, dynamic>>('/anime');

    expect(res.statusCode, 200);
    expect(res.data, {'ok': true});
    expect(clock.sleeps, [const Duration(seconds: 2)]);
  });

  test('NET-3 a missing Retry-After waits 1 second', () async {
    final dio = buildDio(
      (o, i) async => i == 0 ? tooMany() : jsonBody({'ok': true}),
    );
    await dio.get<dynamic>('/anime');
    expect(clock.sleeps, [const Duration(seconds: 1)]);
  });

  test('NET-3 gives up after 2 retries and shows the 429', () async {
    var calls = 0;
    final dio = buildDio((o, i) async {
      calls++;
      return tooMany('1');
    });

    await expectLater(
      dio.get<dynamic>('/anime'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          429,
        ),
      ),
    );
    expect(calls, 3); // first try + 2 retries
  });

  test('NET-3 a Retry-After over 10 s is not waited for', () async {
    var calls = 0;
    final dio = buildDio((o, i) async {
      calls++;
      return tooMany('30');
    });

    await expectLater(dio.get<dynamic>('/anime'), throwsA(isA<DioException>()));
    expect(calls, 1);
    expect(clock.sleeps, isEmpty);
  });

  test('NET-3 other errors are not retried', () async {
    var calls = 0;
    final dio = buildDio((o, i) async {
      calls++;
      return jsonBody({}, status: 500);
    });
    await expectLater(dio.get<dynamic>('/anime'), throwsA(isA<DioException>()));
    expect(calls, 1);
  });

  test('NET-3 Retry-After as an HTTP date is read too', () {
    final now = DateTime.utc(2026, 1, 1, 12);
    final wait = Retry429Interceptor.retryAfter(
      'Thu, 01 Jan 2026 12:00:05 GMT',
      now: now,
    );
    expect(wait, const Duration(seconds: 5));
  });
}
