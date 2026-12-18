import 'package:denuanime/utils/core/error_message.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _dio(DioExceptionType type, {int? status}) {
  final options = RequestOptions(path: '/anime?q=secret');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status),
    message: 'raw dio text /anime?q=secret',
  );
}

void main() {
  group('APP-1 release error text', () {
    test('APP-1 timeout gets a friendly timeout line', () {
      final text = errorMessage(
        _dio(DioExceptionType.receiveTimeout),
        showDetails: false,
      );
      expect(text, ErrorText.timeout);
    });

    test('APP-1 no connection gets the offline line', () {
      final text = errorMessage(
        _dio(DioExceptionType.connectionError),
        showDetails: false,
      );
      expect(text, ErrorText.offline);
    });

    test('APP-1 429 says the server is busy', () {
      final text = errorMessage(
        _dio(DioExceptionType.badResponse, status: 429),
        showDetails: false,
      );
      expect(text, ErrorText.busy);
    });

    test('APP-1 404 says not found', () {
      final text = errorMessage(
        _dio(DioExceptionType.badResponse, status: 404),
        showDetails: false,
      );
      expect(text, ErrorText.notFound);
    });

    test('APP-1 5xx says server trouble', () {
      final text = errorMessage(
        _dio(DioExceptionType.badResponse, status: 503),
        showDetails: false,
      );
      expect(text, ErrorText.server);
    });

    test('APP-1 anything else gets the generic line', () {
      expect(
        errorMessage(const FormatException('bad json'), showDetails: false),
        ErrorText.generic,
      );
      expect(
        errorMessage(_dio(DioExceptionType.unknown), showDetails: false),
        ErrorText.generic,
      );
    });

    test('APP-1 release text never contains the URL or raw message', () {
      for (final type in DioExceptionType.values) {
        final text = errorMessage(_dio(type, status: 500), showDetails: false);
        expect(text, isNot(contains('secret')));
        expect(text, isNot(contains('raw dio text')));
      }
    });

    test('APP-1 debug shows the full error', () {
      final error = _dio(DioExceptionType.receiveTimeout);
      expect(errorMessage(error, showDetails: true), error.toString());
    });
  });
}
