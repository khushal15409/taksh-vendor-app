import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

/// Not signed in, or the account may not use the app (message says why).
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// The server refused the request and said why (wrong OTP, unknown number...).
class BadRequestFailure extends Failure {
  const BadRequestFailure(super.message);
}

/// The server refused a form and named the fields ([fieldErrors]: field name -> message).
class ValidationFailure extends BadRequestFailure {
  const ValidationFailure(super.message, this.fieldErrors);
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, fieldErrors];
}
