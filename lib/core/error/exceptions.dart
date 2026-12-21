/// Errors thrown by the data layer; repositories turn them into [Failure]s.
class AppException implements Exception {
  const AppException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;

  @override
  String toString() => 'AppException: $message${statusCode != null ? ' ($statusCode)' : ''}';
}

class ServerException extends AppException {
  const ServerException([super.message = 'Server error occurred', super.statusCode]);
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection']);
}

class RequestTimeoutException extends AppException {
  const RequestTimeoutException([super.message = 'Request timeout. Please try again.']);
}

/// 401 / 403: not signed in, or not allowed (e.g. account not approved).
class AuthException extends AppException {
  const AuthException([super.message = 'Authentication failed', super.statusCode]);
}

/// 400 / 404 / 422: the server refused the request and said why.
class BadRequestException extends AppException {
  const BadRequestException([super.message = 'Bad request', super.statusCode]);
}

class CacheException extends AppException {
  const CacheException([super.message = 'Cache error occurred']);
}

/// 422 with field errors: [fieldErrors] maps a field name (shop_name, email...) to its first message.
class ValidationException extends BadRequestException {
  const ValidationException(super.message, this.fieldErrors, [super.statusCode]);
  final Map<String, String> fieldErrors;
}
