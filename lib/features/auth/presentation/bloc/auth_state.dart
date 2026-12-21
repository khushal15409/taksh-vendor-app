import 'package:equatable/equatable.dart';

import '../../domain/entities/vendor_session.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// One state for the whole sign-in flow. [message] / [error] carry a one-off notice; the
/// page shows it when [noticeId] changes.
class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.busy = false,
    this.otpSent = false,
    this.message,
    this.error,
    this.noticeId = 0,
  });

  final AuthStatus status;
  final VendorSession? session;

  /// A request is running (sending the code or logging in).
  final bool busy;

  /// The code was sent: the page shows the OTP step.
  final bool otpSent;

  final String? message;
  final String? error;
  final int noticeId;

  AuthState copyWith({
    AuthStatus? status,
    VendorSession? session,
    bool clearSession = false,
    bool? busy,
    bool? otpSent,
    String? message,
    String? error,
    bool notice = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      busy: busy ?? this.busy,
      otpSent: otpSent ?? this.otpSent,
      message: notice ? message : null,
      error: notice ? error : null,
      noticeId: notice ? noticeId + 1 : noticeId,
    );
  }

  @override
  List<Object?> get props => [status, session, busy, otpSent, message, error, noticeId];
}
