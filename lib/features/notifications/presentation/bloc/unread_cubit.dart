import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/auth_state.dart';
import '../../data/repositories/notifications_repository.dart';

/// How many notifications are unread, for the number on the bottom bar.
class UnreadCubit extends Cubit<int> {
  UnreadCubit(this._repo, {Stream<AuthState>? auth}) : super(0) {
    // The next person to sign in must not see the last one's number.
    _auth = auth?.listen((s) {
      if (s.session == null) set(0);
    });
  }
  final NotificationsRepository _repo;
  StreamSubscription<AuthState>? _auth;
  int _token = 0;

  /// Asks the server; when that fails the last number stays.
  Future<void> refresh() async {
    final mine = ++_token;
    final r = await _repo.unreadCount();
    if (mine != _token || isClosed) return;
    r.fold((_) {}, emit);
  }

  /// A newer number is known, so an answer still on its way is ignored.
  void set(int count) {
    _token++;
    emit(count);
  }

  @override
  Future<void> close() {
    _auth?.cancel();
    return super.close();
  }
}
