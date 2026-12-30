import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../../auth/presentation/bloc/registration_state.dart' show VerifyStatus, VerifyUi;
import '../../data/repositories/bank_repository.dart';
import '../../domain/entities/bank_details.dart';

class BankState extends Equatable {
  const BankState({
    this.details,
    this.error,
    this.check = const VerifyUi(),
    this.saving = false,
    this.fieldErrors = const {},
  });

  /// Null until loaded; [error] says why when loading failed.
  final BankDetails? details;
  final String? error;

  /// How the bank's check of the typed account stands.
  final VerifyUi check;
  final bool saving;

  /// What the server said about each field of a refused save.
  final Map<String, String> fieldErrors;

  BankState copyWith({BankDetails? details, VerifyUi? check, bool? saving, Map<String, String>? fieldErrors}) => BankState(
        details: details ?? this.details,
        check: check ?? this.check,
        saving: saving ?? this.saving,
        fieldErrors: fieldErrors ?? this.fieldErrors,
      );

  @override
  List<Object?> get props => [details, error, check, saving, fieldErrors];
}

/// The Bank Details page: reading the account and, while none is on file, checking and saving one.
class BankCubit extends Cubit<BankState> {
  BankCubit(this._repo) : super(const BankState());
  final BankRepository _repo;

  int _checkId = 0;

  /// What is on screen stays until the answer is here. Returns why it failed, if it did.
  Future<String?> load() async {
    if (state.details == null) emit(const BankState());
    final r = await _repo.get();
    if (isClosed) return null;
    return r.fold((f) {
      if (state.details == null) emit(BankState(error: f.message));
      return f.message;
    }, (d) {
      emit(state.copyWith(details: d));
      return null;
    });
  }

  Future<void> verify({required String account, required String ifsc, required String name}) async {
    final mine = ++_checkId;
    emit(state.copyWith(check: const VerifyUi(VerifyStatus.busy, 'Checking\u2026')));
    final r = await _repo.verify(account: account, ifsc: ifsc, name: name);
    if (isClosed || mine != _checkId) return;
    emit(state.copyWith(
      check: r.fold((f) => VerifyUi(VerifyStatus.bad, f.message), (v) {
        if (!v.verified) return VerifyUi(v.unconfigured ? VerifyStatus.warn : VerifyStatus.bad, v.message);
        // The web form's warning when the bank's name does not look like the one typed.
        return (v.match ?? 100) < 70
            ? VerifyUi(VerifyStatus.warn, '${v.message} That name does not look like the one on this form \u2014 check it.', true)
            : VerifyUi(VerifyStatus.ok, v.message, true);
      }),
    ));
  }

  /// The account, IFSC or name was edited: an earlier (or running) check no longer applies.
  void detailsChanged() {
    if (state.check.status == VerifyStatus.idle) return;
    _checkId++;
    emit(state.copyWith(check: const VerifyUi(VerifyStatus.warn, 'Details changed \u2014 verify again.')));
  }

  /// (saved, message). After a save the page is read again and shows the account on file.
  Future<(bool, String)> save(Map<String, String> fields, PickedDoc? file) async {
    emit(state.copyWith(saving: true, fieldErrors: const {}));
    final r = await _repo.save(fields, file);
    final result = r.fold((f) => (false, f.message), (m) => (true, m));
    if (isClosed) return result;
    // Read again after a refusal too: it may have been saved already, here or on the web.
    await load();
    if (!isClosed) {
      emit(state.copyWith(
        saving: false,
        fieldErrors: r.fold((f) => f is ValidationFailure ? f.fieldErrors : const {}, (_) => const {}),
      ));
    }
    return result;
  }
}
