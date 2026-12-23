import 'dart:async';

import 'package:denuanime/utils/core/api_client.dart';
import 'package:denuanime/utils/core/network/api_cache.dart';
import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_adapter.dart';

void main() {
  late FakeClock clock;

  Dio build(FakeAdapter adapter) =>
      ApiClient.create(adapter: adapter, sleep: clock.sleep);

  setUp(() => clock = FakeClock());

  group('NET-4 cache', () {
    test('NET-4 a repeat request is answered from memory', () async {
      final adapter = FakeAdapter((o, i) async => jsonBody({'n': i}));
      final dio = build(adapter);

      final first = await dio.get<Map<String, dynamic>>('/seasons/now');
      final second = await dio.get<Map<String, dynamic>>('/seasons/now');

      expect(adapter.calls, hasLength(1));
      expect(second.data, first.data);
    });

    test('NET-4 different query params are cached separately', () async {
      final adapter = FakeAdapter((o, i) async => jsonBody({'n': i}));
      final dio = build(adapter);

      await dio.get<dynamic>('/anime', queryParameters: {'q': 'a'});
      await dio.get<dynamic>('/anime', queryParameters: {'q': 'b'});
      expect(adapter.calls, hasLength(2));
    });

    test('NET-4 genres are kept for 24 hours', () {
      final options = ApiCache.options(keepFor: ApiCache.genresTtl)!;
      final cache = options.extra![extraKey] as CacheOptions;
      expect(cache.policy, CachePolicy.forceCache);
      expect(cache.maxStale, const Duration(hours: 24));
    });

    test('NET-8 a 200 that is not JSON fails and is not kept', () async {
      final adapter = FakeAdapter(
        (o, i) async => i == 0
            ? ResponseBody.fromString(
                '<html>Wi-Fi login</html>',
                200,
                headers: {
                  Headers.contentTypeHeader: ['text/html'],
                },
              )
            : jsonBody({'ok': 1}),
      );
      final dio = build(adapter);
      Future<Response<Map<String, dynamic>>> genres() => dio.get(
        '/genres/anime',
        options: ApiCache.options(keepFor: ApiCache.genresTtl),
      );

      await expectLater(genres(), throwsA(isA<DioException>()));
      expect((await genres()).data, {'ok': 1});
    });

    test('NET-4 failed responses are not cached', () async {
      final adapter = FakeAdapter(
        (o, i) async =>
            i == 0 ? jsonBody({}, status: 500) : jsonBody({'ok': 1}),
      );
      final dio = build(adapter);

      await expectLater(
        dio.get<dynamic>('/schedules'),
        throwsA(isA<DioException>()),
      );
      final res = await dio.get<Map<String, dynamic>>('/schedules');
      expect(res.data, {'ok': 1});
      expect(adapter.calls, hasLength(2));
    });
  });

  test('NET-5 refresh skips the cache and stores the fresh answer', () async {
    final adapter = FakeAdapter((o, i) async => jsonBody({'n': i}));
    final dio = build(adapter);

    await dio.get<dynamic>('/schedules');
    final fresh = await dio.get<Map<String, dynamic>>(
      '/schedules',
      options: ApiCache.options(refresh: true),
    );
    final after = await dio.get<Map<String, dynamic>>('/schedules');

    expect(adapter.calls, hasLength(2));
    expect(fresh.data, {'n': 1});
    expect(after.data, {'n': 1}); // the refresh replaced the cached copy
  });

  group('NET-6 duplicate requests', () {
    test('NET-6 identical requests in flight share one call', () async {
      final gate = Completer<void>();
      final adapter = FakeAdapter((o, i) async {
        await gate.future;
        return jsonBody({'n': i});
      });
      final dio = build(adapter);

      final a = dio.get<Map<String, dynamic>>('/anime/1/full');
      final b = dio.get<Map<String, dynamic>>('/anime/1/full');
      await Future<void>.delayed(Duration.zero);
      gate.complete();

      final results = await Future.wait([a, b]);
      expect(adapter.calls, hasLength(1));
      expect(results[0].data, results[1].data);
    });

    test(
      'NET-6 a waiting duplicate gets the retried answer, not the 429',
      () async {
        final gate = Completer<void>();
        final adapter = FakeAdapter((o, i) async {
          await gate.future;
          return i == 0
              ? jsonBody(
                  {},
                  status: 429,
                  headers: {
                    'retry-after': ['1'],
                  },
                )
              : jsonBody({'ok': true});
        });
        final dio = build(adapter);

        final a = dio.get<Map<String, dynamic>>('/people/1/full');
        final b = dio.get<Map<String, dynamic>>('/people/1/full');
        await Future<void>.delayed(Duration.zero);
        gate.complete();

        final results = await Future.wait([a, b]);
        expect(results.map((r) => r.data), everyElement({'ok': true}));
        expect(adapter.calls, hasLength(2)); // first try + one retry
      },
    );

    test('NET-6 waiters on a 304 re-check get the cached body', () async {
      final gate = Completer<void>();
      final adapter = FakeAdapter((o, i) async {
        if (i == 0) {
          // stale right away so the next requests re-check with the ETag
          return jsonBody(
            {'n': 'cached'},
            headers: {
              'cache-control': ['public, max-age=0'],
              'etag': ['"v1"'],
            },
          );
        }
        await gate.future;
        return ResponseBody.fromString(
          '',
          304,
          headers: {
            'etag': ['"v1"'],
            'cache-control': ['public, max-age=0'],
          },
        );
      });
      final dio = build(adapter);
      await dio.get<dynamic>('/schedules');

      final a = dio.get<Map<String, dynamic>>('/schedules');
      final b = dio.get<Map<String, dynamic>>('/schedules');
      await Future<void>.delayed(Duration.zero);
      gate.complete();

      final results = await Future.wait([a, b]);
      expect(results.map((r) => r.data), everyElement({'n': 'cached'}));
      expect(adapter.calls, hasLength(2)); // first load + one shared re-check
      expect(adapter.calls[1].headers['if-none-match'], '"v1"');
    });

    test('NET-6 cache hits leave no stuck slot for later requests', () async {
      final adapter = FakeAdapter((o, i) async => jsonBody({'n': i}));
      final dio = build(adapter);

      await dio.get<dynamic>('/anime/3/full');
      await Future.wait([
        dio.get<dynamic>('/anime/3/full'),
        dio.get<dynamic>('/anime/3/full'),
      ]);
      expect(adapter.calls, hasLength(1)); // both answered from memory

      final fresh = await dio.get<Map<String, dynamic>>(
        '/anime/3/full',
        options: ApiCache.options(refresh: true),
      );
      expect(fresh.data, {'n': 1});
      expect(adapter.calls, hasLength(2));
    });

    test(
      'NET-6 waiters get the 429 once retries are used up, without retrying themselves',
      () async {
        final gate = Completer<void>();
        final adapter = FakeAdapter((o, i) async {
          await gate.future;
          return jsonBody(
            {},
            status: 429,
            headers: {
              'retry-after': ['1'],
            },
          );
        });
        final dio = build(adapter);

        final a = dio.get<dynamic>('/people/9/full');
        final b = dio.get<dynamic>('/people/9/full');
        await Future<void>.delayed(Duration.zero);
        gate.complete();

        final is429 = throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            429,
          ),
        );
        // listen to both before either fails
        await Future.wait([expectLater(a, is429), expectLater(b, is429)]);
        expect(adapter.calls, hasLength(3)); // one try + 2 retries, shared
      },
    );

    test('NET-6 a shared failure reaches every waiter', () async {
      final gate = Completer<void>();
      final adapter = FakeAdapter((o, i) async {
        await gate.future;
        return jsonBody({}, status: 500);
      });
      final dio = build(adapter);

      final a = dio.get<dynamic>('/anime/2/full');
      final b = dio.get<dynamic>('/anime/2/full');
      await Future<void>.delayed(Duration.zero);
      gate.complete();

      await Future.wait([
        expectLater(a, throwsA(isA<DioException>())),
        expectLater(b, throwsA(isA<DioException>())),
      ]);
      expect(adapter.calls, hasLength(1));
    });
  });
}
