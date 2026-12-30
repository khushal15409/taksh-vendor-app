import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

/// App start: restore the saved login.
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// "Send OTP" (or "Resend OTP") by mobile or email.
class AuthOtpRequested extends AuthEvent {
  const AuthOtpRequested({required this.contact, required this.isEmail, this.isSalesman = false});
  final String contact;
  final bool isEmail;
  final bool isSalesman;
  @override
  List<Object?> get props => [contact, isEmail, isSalesman];
}

/// "Login" with the code.
class AuthOtpSubmitted extends AuthEvent {
  const AuthOtpSubmitted({required this.contact, required this.isEmail, required this.otp, this.isSalesman = false});
  final String contact;
  final bool isEmail;
  final String otp;
  final bool isSalesman;
  @override
  List<Object?> get props => [contact, isEmail, otp, isSalesman];
}

/// "Change Mobile Number / Email": back to the first step.
class AuthOtpReset extends AuthEvent {
  const AuthOtpReset();
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// The server rejected the token (401) somewhere in the app.
class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
