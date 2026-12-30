import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/registration.dart';
import '../../domain/usecases/registration_usecases.dart';
import 'registration_state.dart';

/// The vendor registration wizard: step 1 check, PAN / bank checks, and the final submit.
class RegistrationCubit extends Cubit<RegistrationState> {
  RegistrationCubit({
    required GetStatesUseCase getStates,
    required CheckGstUseCase checkGst,
    required CheckNonGstUseCase checkNonGst,
    required VerifyPanUseCase verifyPan,
    required VerifyBankUseCase verifyBank,
    required SubmitRegistrationUseCase submit,
  })  : _getStates = getStates,
        _checkGst = checkGst,
        _checkNonGst = checkNonGst,
        _verifyPan = verifyPan,
        _verifyBank = verifyBank,
        _submit = submit,
        super(const RegistrationState());

  final GetStatesUseCase _getStates;
  final CheckGstUseCase _checkGst;
  final CheckNonGstUseCase _checkNonGst;
  final VerifyPanUseCase _verifyPan;
  final VerifyBankUseCase _verifyBank;
  final SubmitRegistrationUseCase _submit;

  Future<void> loadStates() async {
    final result = await _getStates();
    result.fold((_) {}, (list) {
      if (!isClosed && list.isNotEmpty) emit(state.copyWith(states: list));
    });
  }

  Future<void> checkGst(String gstin) async {
    emit(state.copyWith(checking: true));
    final result = await _checkGst(gstin);
    _afterCheck(result);
  }

  Future<void> checkNonGst(Map<String, String> form) async {
    emit(state.copyWith(checking: true));
    final result = await _checkNonGst(form);
    _afterCheck(result);
  }

  void _afterCheck(Either<Failure, BusinessCheck> result) {
    if (isClosed) return;
    result.fold(
      (f) => emit(state.copyWith(checking: false, notice: true, error: f.message)),
      (check) => emit(
        state.copyWith(
          checking: false,
          check: check,
          // A non-GST check already verified the PAN (same as the web form's "Verified in step 1").
          pan: check.panVerified ? const VerifyUi(VerifyStatus.ok, 'Verified in step 1.', true) : const VerifyUi(),
          bank: const VerifyUi(),
        ),
      ),
    );
  }

  /// "Change": back to the question, the checked values unlock.
  void clearCheck() => emit(state.copyWith(clearCheck: true, pan: const VerifyUi(), bank: const VerifyUi()));

  Future<void> verifyPan(String pan) async {
    emit(state.copyWith(pan: const VerifyUi(VerifyStatus.busy, 'Checking…')));
    final result = await _verifyPan(pan);
    if (isClosed) return;
    emit(state.copyWith(pan: _ui(result)));
  }

  Future<void> verifyBank({required String account, required String ifsc, required String name}) async {
    emit(state.copyWith(bank: const VerifyUi(VerifyStatus.busy, 'Checking…')));
    final result = await _verifyBank(account: account, ifsc: ifsc, name: name);
    if (isClosed) return;
    emit(state.copyWith(bank: _ui(result)));
  }

  /// The details were edited, so an earlier tick no longer applies.
  void resetPan() {
    if (state.pan.status == VerifyStatus.idle || state.check?.panVerified == true) return;
    emit(state.copyWith(pan: const VerifyUi(VerifyStatus.warn, 'Details changed — verify again.')));
  }

  void resetBank() {
    if (state.bank.status == VerifyStatus.idle) return;
    emit(state.copyWith(bank: const VerifyUi(VerifyStatus.warn, 'Details changed — verify again.')));
  }

  Future<void> submit(RegistrationSubmission submission) async {
    emit(state.copyWith(submitting: true));
    final result = await _submit(submission);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          submitting: false,
          notice: true,
          error: failure.message,
          fieldErrors: failure is ValidationFailure ? failure.fieldErrors : const {},
        ),
      ),
      (message) => emit(state.copyWith(submitting: false, submitted: true, successMessage: message)),
    );
  }

  VerifyUi _ui(Either<Failure, VerificationResult> result) => verifyUiOf(result);
}

/// What a PAN / bank check's answer looks like under its button.
VerifyUi verifyUiOf(Either<Failure, VerificationResult> result) {
  return result.fold(
    (f) => VerifyUi(VerifyStatus.bad, f.message),
    (r) {
      if (r.verified) {
        // The web form's warning when the name does not look like the one on the form.
        if (r.match != null && r.match! < 70) {
          return VerifyUi(
            VerifyStatus.warn,
            '${r.message} That name does not look like the one on this form — check it.',
            true,
          );
        }
        return VerifyUi(VerifyStatus.ok, r.message, true);
      }
      return VerifyUi(r.unconfigured ? VerifyStatus.warn : VerifyStatus.bad, r.message);
    },
  );
}
