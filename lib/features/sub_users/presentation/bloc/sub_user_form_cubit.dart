import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../data/repositories/sub_users_repository.dart';
import '../../domain/entities/sub_user.dart';

class SubUserFormState extends Equatable {
  const SubUserFormState({this.data, this.error, this.saving = false});

  /// Null until loaded; [error] says why when loading failed.
  final SubUserFormData? data;
  final String? error;
  final bool saving;

  @override
  List<Object?> get props => [data, error, saving];
}

/// Adding a sub user (no id) or changing one.
class SubUserFormCubit extends Cubit<SubUserFormState> {
  SubUserFormCubit(this._repo, this._id) : super(const SubUserFormState());
  final SubUsersRepository _repo;
  final String? _id;

  Future<void> load() async {
    emit(const SubUserFormState());
    final r = await _repo.form(_id);
    if (isClosed) return;
    emit(r.fold((f) => SubUserFormState(error: f.message), (d) => SubUserFormState(data: d)));
  }

  /// (saved, message, what the server said about each field).
  Future<(bool, String, Map<String, String>)> save(SubUserDraft draft) async {
    emit(SubUserFormState(data: state.data, saving: true));
    final r = await _repo.save(draft, id: _id);
    if (!isClosed) emit(SubUserFormState(data: state.data));
    return r.fold(
      (f) => (false, f.message, f is ValidationFailure ? f.fieldErrors : const <String, String>{}),
      (m) => (true, m, const <String, String>{}),
    );
  }
}
