import 'package:equatable/equatable.dart';

import '../../domain/entities/registration.dart';

/// How a PAN / bank check stands, for the Verify strip.
enum VerifyStatus { idle, busy, ok, warn, bad }

class VerifyUi extends Equatable {
  const VerifyUi([this.status = VerifyStatus.idle, this.message = '', this.verified = false]);
  final VerifyStatus status;
  final String message;

  /// The check passed (also true when it passed with a name-mismatch warning). Sent as pan_verified / bank_verified.
  final bool verified;

  @override
  List<Object?> get props => [status, message, verified];
}

class RegistrationState extends Equatable {
  const RegistrationState({
    this.states = const [],
    this.check,
    this.checking = false,
    this.pan = const VerifyUi(),
    this.bank = const VerifyUi(),
    this.submitting = false,
    this.submitted = false,
    this.successMessage,
    this.error,
    this.fieldErrors = const {},
    this.noticeId = 0,
  });

  final List<String> states;

  /// The passed step 1 check (null until step 1 is done).
  final BusinessCheck? check;
  final bool checking;
  final VerifyUi pan;
  final VerifyUi bank;
  final bool submitting;
  final bool submitted;
  final String? successMessage;

  /// A one-off notice (shown when [noticeId] changes) and, after a refused submit, the fields it named.
  final String? error;
  final Map<String, String> fieldErrors;
  final int noticeId;

  RegistrationState copyWith({
    List<String>? states,
    BusinessCheck? check,
    bool clearCheck = false,
    bool? checking,
    VerifyUi? pan,
    VerifyUi? bank,
    bool? submitting,
    bool? submitted,
    String? successMessage,
    String? error,
    Map<String, String>? fieldErrors,
    bool notice = false,
  }) {
    return RegistrationState(
      states: states ?? this.states,
      check: clearCheck ? null : (check ?? this.check),
      checking: checking ?? this.checking,
      pan: pan ?? this.pan,
      bank: bank ?? this.bank,
      submitting: submitting ?? this.submitting,
      submitted: submitted ?? this.submitted,
      successMessage: successMessage ?? this.successMessage,
      error: notice ? error : null,
      fieldErrors: notice ? (fieldErrors ?? const {}) : const {},
      noticeId: notice ? noticeId + 1 : noticeId,
    );
  }

  @override
  List<Object?> get props =>
      [states, check, checking, pan, bank, submitting, submitted, successMessage, error, fieldErrors, noticeId];
}
