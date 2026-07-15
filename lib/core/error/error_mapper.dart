import 'package:dio/dio.dart';

/// Converts a caught error into copy that's safe to show a user — never
/// raw exception text (stack traces, internal messages), always something
/// actionable.
String friendlyErrorMessage(Object error) {
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return "Couldn't connect. Check your internet and try again.";
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 401 || status == 403) {
          return 'Your session needs a refresh — try logging in again.';
        }
        if (status == 404) {
          return "That content isn't available right now.";
        }
        if (status == 429) {
          return 'Too many requests — give it a moment and try again.';
        }
        return 'Spotify had a problem answering that request.';
      case DioExceptionType.cancel:
        return 'Request cancelled.';
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
      case DioExceptionType.transformTimeout:
        return 'Something went wrong. Please try again.';
    }
  }
  return 'Something went wrong. Please try again.';
}
