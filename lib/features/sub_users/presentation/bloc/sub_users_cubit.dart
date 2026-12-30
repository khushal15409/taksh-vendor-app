import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/sub_users_repository.dart';
import '../../domain/entities/sub_user.dart';

class SubUsersState extends Equatable {
  const SubUsersState({this.users, this.sections = const [], this.busy = const {}, this.error});

  /// Null until loaded; [error] says why when loading failed.
  final List<SubUser>? users;
  final List<PermissionSection> sections;

  /// Ids being switched or removed.
  final Set<int> busy;
  final String? error;

  SubUsersState copyWith({List<SubUser>? users, List<PermissionSection>? sections, Set<int>? busy}) =>
      SubUsersState(users: users ?? this.users, sections: sections ?? this.sections, busy: busy ?? this.busy);

  @override
  List<Object?> get props => [users, sections, busy, error];
}

/// The shop's staff logins: the list, switching one on or off, and removing one.
class SubUsersCubit extends Cubit<SubUsersState> {
  SubUsersCubit(this._repo) : super(const SubUsersState()) {
    _changes = _repo.changes.listen((_) => load());
  }
  final SubUsersRepository _repo;
  late final StreamSubscription<void> _changes;
  int _token = 0;

  /// What is on screen stays until the answer is here. Returns why it failed, if it did.
  Future<String?> load() async {
    final mine = ++_token;
    if (state.users == null) emit(const SubUsersState());
    final r = await _repo.list();
    if (isClosed || mine != _token) return null;
    return r.fold((f) {
      if (state.users == null) emit(SubUsersState(error: f.message));
      return f.message;
    }, (d) {
      emit(state.copyWith(users: d.users, sections: d.sections));
      return null;
    });
  }

  /// Returns the server's message.
  Future<String> setActive(SubUser user, {required bool active}) => _change(user.id, () async {
        final r = await _repo.setActive(user.id, active: active);
        return r.fold((f) => (null, f.message), (ok) => ([for (final u in state.users!) u.id == user.id ? ok.$1 : u], ok.$2));
      });

  Future<String> remove(SubUser user) => _change(user.id, () async {
        final r = await _repo.remove(user.id);
        return r.fold((f) => (null, f.message), (m) => ([for (final u in state.users!) if (u.id != user.id) u], m));
      });

  Future<String> _change(int id, Future<(List<SubUser>?, String)> Function() call) async {
    emit(state.copyWith(busy: {...state.busy, id}));
    final (users, message) = await call();
    if (isClosed) return message;
    _token++; // a list asked for before this change is old now
    emit(state.copyWith(users: users, busy: {...state.busy}..remove(id)));
    // The full list again: it also shows what stands when the change was refused.
    unawaited(load());
    return message;
  }

  @override
  Future<void> close() {
    _changes.cancel();
    return super.close();
  }
}
