import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../../auth/presentation/bloc/registration_state.dart' show VerifyStatus, VerifyUi;
import '../../data/repositories/settings_repository.dart';
import '../../domain/entities/business_profile.dart';

enum SettingsForm { gst, pan }

class SettingsState extends Equatable {
  const SettingsState({
    this.profile,
    this.error,
    this.asking = false,
    this.checking = false,
    this.check,
    this.checkError,
    this.pan,
    this.saving,
    this.gstErrors = const {},
    this.panErrors = const {},
    this.gstSaves = 0,
    this.panSaves = 0,
  });

  /// Null until loaded; [error] says why when loading failed.
  final BusinessProfile? profile;
  final String? error;

  /// The "Do you have a GST number?" question is open instead of the GST form.
  final bool asking;
  final bool checking;

  /// A business check passed just now, to be saved with the GST form.
  final BusinessCheck? check;
  final String? checkError;

  /// How the check of the typed PAN stands; null while the PAN on file was not touched.
  final VerifyUi? pan;

  /// The form being saved.
  final SettingsForm? saving;

  /// What the server said about each field of a refused save.
  final Map<String, String> gstErrors;
  final Map<String, String> panErrors;

  /// How often each form was saved: a saved form starts again from what is on file.
  final int gstSaves;
  final int panSaves;

  /// The check whose values are locked in the GST form.
  BusinessCheck? get plan => check ?? profile?.plan;

  VerifyUi get panUi =>
      pan ?? (profile?.panVerified == true ? const VerifyUi(VerifyStatus.ok, 'Verified earlier.', true) : const VerifyUi());

  /// Nullable values are passed as functions, so that they can be cleared.
  SettingsState copyWith({
    BusinessProfile? profile,
    bool? asking,
    bool? checking,
    BusinessCheck? Function()? check,
    String? Function()? checkError,
    VerifyUi? Function()? pan,
    SettingsForm? Function()? saving,
    Map<String, String>? gstErrors,
    Map<String, String>? panErrors,
    int? gstSaves,
    int? panSaves,
  }) =>
      SettingsState(
        profile: profile ?? this.profile,
        asking: asking ?? this.asking,
        checking: checking ?? this.checking,
        check: check == null ? this.check : check(),
        checkError: checkError == null ? this.checkError : checkError(),
        pan: pan == null ? this.pan : pan(),
        saving: saving == null ? this.saving : saving(),
        gstErrors: gstErrors ?? this.gstErrors,
        panErrors: panErrors ?? this.panErrors,
        gstSaves: gstSaves ?? this.gstSaves,
        panSaves: panSaves ?? this.panSaves,
      );

  @override
  List<Object?> get props =>
      [profile, error, asking, checking, check, checkError, pan, saving, gstErrors, panErrors, gstSaves, panSaves];
}

/// The Settings page: reading the business profile, the GST / non-GST check, and saving GST and PAN details.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repo) : super(const SettingsState());
  final SettingsRepository _repo;

  int _panCheckId = 0;

  /// What is on screen stays until the answer is here. Returns why it failed, if it did.
  Future<String?> load() async {
    if (state.profile == null) emit(const SettingsState());
    final r = await _repo.get();
    if (isClosed) return null;
    return r.fold((f) {
      if (state.profile == null) emit(SettingsState(error: f.message));
      return f.message;
    }, (p) {
      final was = state.profile;
      final samePan = was == null ||
          (was.panNumber == p.panNumber && was.panVerified == p.panVerified && was.panLocked == p.panLocked);
      // Another PAN on file (the non-GST check sets it): what was said about the old one is over.
      emit(state.copyWith(profile: p, pan: samePan ? null : () => null));
      return null;
    });
  }

  /* ---- GST ---- */

  /// "Change" / "Run the check": a check passed just now is dropped.
  void ask() => emit(state.copyWith(asking: true, check: () => null, checkError: () => null, gstErrors: const {}));

  /// "Keep the checked details" / "Skip for now": back to what is on file.
  void keep() => emit(state.copyWith(asking: false, checkError: () => null));

  Future<void> checkGst(String gstin) => _check(_repo.checkGst(gstin));

  Future<void> checkNonGst(Map<String, String> form) => _check(_repo.checkNonGst(form));

  Future<void> _check(ResultFuture<BusinessCheck> call) async {
    emit(state.copyWith(checking: true, checkError: () => null));
    final r = await call;
    if (isClosed) return;
    emit(r.fold(
      (f) => state.copyWith(checking: false, checkError: () => f.message),
      (c) => state.copyWith(checking: false, asking: false, check: () => c),
    ));
  }

  /// (saved, message). After a save the page is read again.
  Future<(bool, String)> saveGst(String gstNumber, Map<String, PickedDoc> files) async {
    emit(state.copyWith(saving: () => SettingsForm.gst, gstErrors: const {}));
    final r = await _repo.saveGst({'gst_number': gstNumber, 'gst_plan': state.check?.token ?? ''}, files);
    final result = r.fold((f) => (false, f.message), (m) => (true, m));
    if (isClosed) return result;
    if (result.$1) await load();
    if (isClosed) return result;
    emit(r.fold(
      (f) => state.copyWith(saving: () => null, gstErrors: _fields(f)),
      (_) => state.copyWith(saving: () => null, check: () => null, gstSaves: state.gstSaves + 1),
    ));
    return result;
  }

  /* ---- PAN ---- */

  Future<void> verifyPan(String pan) async {
    final mine = ++_panCheckId;
    emit(state.copyWith(pan: () => const VerifyUi(VerifyStatus.busy, 'Checking\u2026')));
    final r = await _repo.verifyPan(pan);
    if (isClosed || mine != _panCheckId) return;
    final ui = r.fold(
      (f) => VerifyUi(VerifyStatus.bad, f.message),
      (v) => VerifyUi(v.verified ? VerifyStatus.ok : (v.unconfigured ? VerifyStatus.warn : VerifyStatus.bad), v.message, v.verified),
    );
    emit(state.copyWith(pan: () => ui));
  }

  /// The PAN was edited: an earlier (or running) check no longer applies.
  void panChanged() {
    if (state.panUi.status == VerifyStatus.idle) return;
    _panCheckId++;
    emit(state.copyWith(pan: () => const VerifyUi(VerifyStatus.warn, 'Details changed \u2014 verify again.')));
  }

  Future<(bool, String)> savePan(String pan, Map<String, PickedDoc> files) async {
    emit(state.copyWith(saving: () => SettingsForm.pan, panErrors: const {}));
    final r = await _repo.savePan({'pan_number': pan}, files);
    final result = r.fold((f) => (false, f.message), (m) => (true, m));
    if (isClosed) return result;
    if (result.$1) await load();
    if (isClosed) return result;
    emit(r.fold(
      (f) => state.copyWith(saving: () => null, panErrors: _fields(f)),
      (_) => state.copyWith(saving: () => null, pan: () => null, panSaves: state.panSaves + 1),
    ));
    return result;
  }

  Map<String, String> _fields(Failure f) => f is ValidationFailure ? f.fieldErrors : const {};
}
