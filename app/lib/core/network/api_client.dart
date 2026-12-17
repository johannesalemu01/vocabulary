import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Why a request failed, so screens can tell "you're offline" apart from "the server said no".
enum ApiErrorKind { offline, notFound, server, badResponse }

class ApiException implements Exception {
  const ApiException(this.kind, this.message, {this.statusCode, this.code, this.details = const {}});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  /// The backend's error code, e.g. `NOT_FOUND` or `RATE_LIMITED`.
  final String? code;

  /// The full error object from the backend, e.g. with `suggestions` on a dictionary miss.
  final Map<String, dynamic> details;

  bool get isOffline => kind == ApiErrorKind.offline;

  @override
  String toString() => 'ApiException($kind, $statusCode, $code): $message';
}

typedef Json = Map<String, dynamic>;

/// Thin wrapper over Dio for the WordDaily backend (`/api/v1`). Unwraps the `{ data }` envelope
/// and maps every failure to [ApiException].
class ApiClient {
  ApiClient({Dio? dio, String baseUrl = AppConfig.apiBaseUrl})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: '$baseUrl/api/v1',
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 12),
                responseType: ResponseType.json,
                headers: {'Accept': 'application/json'},
              ),
            );

  final Dio _dio;

  /// Returns the full decoded body (`{ data, pagination? }`).
  Future<Json> getEnvelope(String path, {Map<String, Object?>? query}) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: query == null ? null : ({...query}..removeWhere((_, value) => value == null)),
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || !body.containsKey('data')) {
        throw const ApiException(ApiErrorKind.badResponse, 'Unexpected response from the server.');
      }
      return body;
    } on DioException catch (error) {
      throw _map(error);
    }
  }

  /// Returns the `data` object of the response.
  Future<Json> getData(String path, {Map<String, Object?>? query}) async {
    final data = (await getEnvelope(path, query: query))['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(ApiErrorKind.badResponse, 'Unexpected response from the server.');
    }
    return data;
  }

  ApiException _map(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorKind.offline, "Can't reach WordDaily right now.");
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final body = error.response?.data;
        final serverError = body is Map<String, dynamic> ? body['error'] : null;
        final code = serverError is Map<String, dynamic> ? serverError['code'] as String? : null;
        final message = serverError is Map<String, dynamic> ? serverError['message'] as String? : null;
        return ApiException(
          status == 404 ? ApiErrorKind.notFound : ApiErrorKind.server,
          message ?? 'Something went wrong on our side.',
          statusCode: status,
          code: code,
          details: serverError is Map<String, dynamic> ? serverError : const {},
        );
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorKind.badResponse, 'Unexpected response from the server.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        return const ApiException(ApiErrorKind.offline, "Can't reach WordDaily right now.");
    }
  }
}
