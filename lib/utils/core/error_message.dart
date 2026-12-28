import 'package:denuanime/features/anime/domain/entities/exception/unavailable_anime_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// User-facing lines for failed network calls (release builds).
abstract final class ErrorText {
  // no "try again" here: the error card already has a Try again button
  static const timeout = "The server took too long to answer.";
  static const offline = "No internet connection.";
  static const busy = "Too many requests right now. Wait a moment.";
  static const notFound = "We couldn't find that.";
  static const server = "The server is having trouble right now.";
  static const generic = "Something went wrong.";
}

/// Turns any caught error into text that is safe to show on screen.
/// Debug shows the raw error for diagnosis; release maps Dio failures to a
/// short line by type so URLs, query params and stack text never reach users.
String errorMessage(Object error, {bool showDetails = kDebugMode}) {
  if (error is UnavailableAnimeException) {
    return UnavailableAnimeException.message;
  }
  if (showDetails) return error.toString();
  if (error is! DioException) return ErrorText.generic;

  return switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => ErrorText.timeout,
    DioExceptionType.connectionError => ErrorText.offline,
    DioExceptionType.badResponse => switch (error.response?.statusCode ?? 0) {
      429 => ErrorText.busy,
      404 => ErrorText.notFound,
      >= 500 => ErrorText.server,
      _ => ErrorText.generic,
    },
    _ => ErrorText.generic,
  };
}
