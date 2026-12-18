import 'dart:async';

import 'package:dio/dio.dart';

/// Merges identical GET requests that are in flight at the same time: the
/// first goes out, later ones wait and get its answer (or its error).
///
/// Order matters (see ApiClient): it sits after the cache, so a 304 is
/// already turned into the cached body before waiters get it, and after the
/// 429 retry, so waiters get the retried answer instead of the 429. The
/// retried copy carries the owner's slot, so its response completes the
/// waiters. Each owner remembers its exact slot, so a late finish can never
/// clear a newer request's slot. Waiters share the owner's data object
/// (fine while fromJson only reads it).
class DedupeInterceptor extends Interceptor {
  static const skipKey = 'dedupeSkip';
  static const _ownerKey = 'dedupeOwner';

  final Map<String, Completer<Response<dynamic>>> _inFlight = {};

  String _key(RequestOptions o) => '${o.method} ${o.uri}';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.method != 'GET' || options.extra[skipKey] == true) {
      return handler.next(options);
    }

    final key = _key(options);
    final running = _inFlight[key];
    if (running == null) {
      final completer = Completer<Response<dynamic>>();
      // nobody may be waiting; don't let an error go unhandled
      completer.future.ignore();
      _inFlight[key] = completer;
      options.extra[_ownerKey] = completer;
      return handler.next(options);
    }

    try {
      final shared = await running.future;
      handler.resolve(
        Response<dynamic>(
          data: shared.data,
          headers: shared.headers,
          statusCode: shared.statusCode,
          statusMessage: shared.statusMessage,
          extra: shared.extra,
          requestOptions: options,
        ),
      );
    } on DioException catch (e) {
      handler.reject(e.copyWith(requestOptions: options));
    }
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    // a 304 only arrives here empty if the cache lost its copy mid-check;
    // fail it cleanly so Try again refetches, instead of an empty body
    if (response.statusCode == 304 && response.data == null) {
      final err = DioException.badResponse(
        statusCode: 304,
        requestOptions: response.requestOptions,
        response: response,
      );
      _finish(response.requestOptions)?.completeError(err);
      return handler.reject(err, true);
    }
    _finish(response.requestOptions)?.complete(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _finish(err.requestOptions)?.completeError(err);
    handler.next(err);
  }

  Completer<Response<dynamic>>? _finish(RequestOptions options) {
    final owned = options.extra[_ownerKey];
    if (owned is! Completer<Response<dynamic>>) return null;
    final key = _key(options);
    // only free the slot if it's still ours, not a newer identical request's
    if (identical(_inFlight[key], owned)) _inFlight.remove(key);
    return owned.isCompleted ? null : owned;
  }
}
