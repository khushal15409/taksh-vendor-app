import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/session_events.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Sign-in state for the whole app (one instance, also read by the router guard).
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required SendOtpToMobileUseCase sendOtpToMobile,
    required SendOtpToEmailUseCase sendOtpToEmail,
    required VerifyOtpUseCase verifyOtp,
    required RestoreSessionUseCase restoreSession,
    required LogoutUseCase logout,
    required SessionEvents sessionEvents,
  })  : _sendOtpToMobile = sendOtpToMobile,
        _sendOtpToEmail = sendOtpToEmail,
        _verifyOtp = verifyOtp,
        _restoreSession = restoreSession,
        _logout = logout,
        super(const AuthState()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthOtpRequested>(_onOtpRequested);
    on<AuthOtpSubmitted>(_onOtpSubmitted);
    on<AuthOtpReset>((e, emit) => emit(state.copyWith(otpSent: false)));
    on<AuthLogoutRequested>(_onLogout);
    on<AuthSessionExpired>(_onExpired);

    _expiredSub = sessionEvents.expired.listen((_) => add(const AuthSessionExpired()));
  }

  final SendOtpToMobileUseCase _sendOtpToMobile;
  final SendOtpToEmailUseCase _sendOtpToEmail;
  final VerifyOtpUseCase _verifyOtp;
  final RestoreSessionUseCase _restoreSession;
  final LogoutUseCase _logout;
  late final StreamSubscription<void> _expiredSub;

  Future<void> _onCheck(AuthCheckRequested event, Emitter<AuthState> emit) async {
    final result = await _restoreSession();
    result.fold(
      (failure) => emit(state.copyWith(status: AuthStatus.unauthenticated, clearSession: true)),
      (session) => emit(
        session == null
            ? state.copyWith(status: AuthStatus.unauthenticated, clearSession: true)
            : state.copyWith(status: AuthStatus.authenticated, session: session),
      ),
    );
  }

  Future<void> _onOtpRequested(AuthOtpRequested event, Emitter<AuthState> emit) async {
    emit(state.copyWith(busy: true));
    final result = event.isEmail
        ? await _sendOtpToEmail(event.contact, isSalesman: event.isSalesman)
        : await _sendOtpToMobile(event.contact, isSalesman: event.isSalesman);
    result.fold(
      (failure) => emit(state.copyWith(busy: false, notice: true, error: failure.message)),
      (message) => emit(state.copyWith(busy: false, otpSent: true, notice: true, message: message)),
    );
  }

  Future<void> _onOtpSubmitted(AuthOtpSubmitted event, Emitter<AuthState> emit) async {
    emit(state.copyWith(busy: true));
    final result = await _verifyOtp(
      contact: event.contact,
      isEmail: event.isEmail,
      otp: event.otp,
      isSalesman: event.isSalesman,
    );
    result.fold(
      (failure) => emit(state.copyWith(busy: false, notice: true, error: failure.message)),
      (session) => emit(
        state.copyWith(status: AuthStatus.authenticated, session: session, busy: false, otpSent: false),
      ),
    );
  }

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _logout();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void _onExpired(AuthSessionExpired event, Emitter<AuthState> emit) {
    if (state.status != AuthStatus.authenticated) return; // a failed login is not a lost session
    emit(const AuthState(status: AuthStatus.unauthenticated, error: 'Your session has expired. Please login again.', noticeId: 1));
  }

  @override
  Future<void> close() {
    _expiredSub.cancel();
    return super.close();
  }
}
