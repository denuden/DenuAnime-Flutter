import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers Dio requests without a network and records every call.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options, int callIndex)
  respond;
  final List<RequestOptions> calls = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    calls.add(options);
    return respond(options, calls.length - 1);
  }

  @override
  void close({bool force = false}) {}
}

/// A JSON body like Tenrai's: cacheable for 10 minutes.
ResponseBody jsonBody(
  Object data, {
  int status = 200,
  Map<String, List<String>> headers = const {},
}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      'cache-control': ['public, max-age=600'],
      ...headers,
    },
  );
}

/// Clock that only moves when the code under test "sleeps".
class FakeClock {
  DateTime now = DateTime(2026, 1, 1);
  final List<Duration> sleeps = [];

  Future<void> sleep(Duration d) async {
    sleeps.add(d);
    // requests that already left reach the adapter before time moves on
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    now = now.add(d);
  }
}
