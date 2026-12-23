import 'package:dio/dio.dart';

/// Turns a 200 that isn't JSON (a hotel Wi-Fi login page) into an error, before
/// the cache can store it. Runs before DioCacheInterceptor (see ApiClient).
class JsonOnlyInterceptor extends Interceptor {
  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    // a 304 has no body yet: the cache fills it in next
    if (response.statusCode == 304 || response.data is Map) {
      return handler.next(response);
    }
    handler.reject(
      DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'The answer is not JSON',
      ),
      true,
    );
  }
}
