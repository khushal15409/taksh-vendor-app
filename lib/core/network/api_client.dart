import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';
import '../error/exceptions.dart';
import '../utils/secure_store.dart';
import 'session_events.dart';

/// Dio wrapper, same behaviour as taksh_e_commerce's ApiClient:
/// adds the Bearer token, signs out on 401, maps every failure to a typed [AppException].
class ApiClient {
  ApiClient({
    required SecureStore secureStore,
    required SessionEvents sessionEvents,
    String baseUrl = ApiConstants.baseUrl,
  })  : _secureStore = secureStore,
        _sessionEvents = sessionEvents {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        validateStatus: (s) => s != null && s >= 200 && s < 300,
        headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _secureStore.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 && error.requestOptions.extra['public'] != true) {
            // The token is no longer valid: forget it and send the person to login.
            await _secureStore.clearToken();
            await _secureStore.clearSession();
            _sessionEvents.notifyExpired();
          }
          return handler.next(error);
        },
      ),
    );
  }

  late final Dio _dio;
  final SecureStore _secureStore;
  final SessionEvents _sessionEvents;

  /// GET. Set [public] for endpoints that need no token (a 401 there is not a lost session).
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) =>
      _send(() => _dio.get(path, queryParameters: query, options: Options(extra: {'public': public})));

  /// POST. [timeout] lets uploads (registration documents) take longer than the default.
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) => _send(
        () => _dio.post(
          path,
          data: data,
          options: Options(extra: {'public': public}, sendTimeout: timeout, receiveTimeout: timeout),
        ),
      );

  Future<Response<dynamic>> put(String path, {Object? data, Duration? timeout}) => _send(
        () => _dio.put(
          path,
          data: data,
          options: Options(sendTimeout: timeout, receiveTimeout: timeout),
        ),
      );

  Future<Response<dynamic>> delete(String path) => _send(() => _dio.delete(path));

  Future<Response<dynamic>> _send(Future<Response<dynamic>> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw _toException(e);
    }
  }

  AppException _toException(DioException e) {
    // Not an exhaustive `switch` on purpose: newer dio versions add error types (e.g. transformTimeout),
    // and an exhaustive switch then stops compiling. Anything unlisted falls through to a generic error.
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const RequestTimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badCertificate:
        return const ServerException('Invalid certificate');
      case DioExceptionType.cancel:
        return const ServerException('Request cancelled');
      case DioExceptionType.badResponse:
        return _fromResponse(e);
      default:
        if (e.error != null && e.error.toString().contains('SocketException')) {
          return const NetworkException();
        }
        return ServerException(e.message ?? 'An unexpected error occurred');
    }
  }

  AppException _fromResponse(DioException e) {
    final status = e.response?.statusCode;
    final message = _message(e.response?.data);
    if (kDebugMode) debugPrint('API error $status ${e.requestOptions.path}: $message');
    switch (status) {
      case 422:
        final fields = _fieldErrors(e.response?.data);
        if (fields.isNotEmpty) return ValidationException(message ?? 'Please check the form.', fields, status);
        return BadRequestException(message ?? 'Request failed', status);
      case 400:
      case 404:
        return BadRequestException(message ?? 'Request failed', status);
      case 401:
        return AuthException(message ?? 'Unauthorized. Please login again.', status);
      case 403:
        // Carries the reason (not approved, switched off...) - show it as is.
        return AuthException(message ?? 'Access forbidden.', status);
      case 429:
        return BadRequestException(message ?? 'Too many attempts. Please try again later.', status);
      default:
        return ServerException(message ?? 'Server error. Please try again.', status);
    }
  }

  /// Laravel's error bag as field -> first message ("shop_images.0" counts as "shop_images").
  Map<String, String> _fieldErrors(dynamic body) {
    if (body is! Map) return const {};
    final errors = body['errors'] ?? (body['data'] is Map ? (body['data'] as Map)['errors'] : null);
    if (errors is! Map) return const {};
    final out = <String, String>{};
    errors.forEach((k, v) {
      final name = '$k'.split('.').first;
      final text = v is List && v.isNotEmpty ? '${v.first}' : '$v';
      out.putIfAbsent(name, () => text);
    });
    return out;
  }

  /// First validation error if there are field errors, else the envelope's message.
  String? _message(dynamic body) {
    if (body is! Map) return null;
    final errors = body['errors'] ?? (body['data'] is Map ? (body['data'] as Map)['errors'] : null);
    if (errors is Map && errors.isNotEmpty) {
      final parts = <String>[];
      for (final v in errors.values) {
        if (v is List && v.isNotEmpty) {
          parts.add(v.first.toString());
        } else if (v != null) {
          parts.add(v.toString());
        }
      }
      if (parts.isNotEmpty) return parts.join('\n');
    }
    final m = body['message'];
    return m is String && m.isNotEmpty ? m : null;
  }
}
