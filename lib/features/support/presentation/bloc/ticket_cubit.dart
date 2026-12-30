import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../auth/domain/entities/registration.dart' show PickedDoc;
import '../../data/repositories/support_repository.dart';
import '../../domain/entities/ticket.dart';

class TicketState extends Equatable {
  const TicketState({this.detail, this.error, this.busy = false});

  /// Null until loaded; [error] says why when loading failed.
  final TicketDetail? detail;
  final String? error;

  /// A reply or the closing is on its way.
  final bool busy;

  @override
  List<Object?> get props => [detail, error, busy];
}

/// One ticket: the conversation, replying and closing.
class TicketCubit extends Cubit<TicketState> {
  TicketCubit(this._repo, this._id) : super(const TicketState());
  final SupportRepository _repo;
  final String _id;

  int _token = 0;

  /// What is on screen stays until the answer is here. Returns why it failed, if it did.
  Future<String?> load() async {
    final mine = ++_token;
    if (state.detail == null) emit(const TicketState());
    final r = await _repo.detail(_id);
    if (isClosed || mine != _token) return null; // a reply sent meanwhile brought a newer conversation
    return r.fold((f) {
      if (state.detail == null) emit(TicketState(error: f.message));
      return f.message;
    }, (d) {
      emit(TicketState(detail: d, busy: state.busy));
      return null;
    });
  }

  /// (sent, message).
  Future<(bool, String)> reply(String message, PickedDoc? file) => _do(() => _repo.reply(_id, message, file));

  Future<(bool, String)> closeTicket() => _do(() => _repo.close(_id));

  Future<(bool, String)> _do(Future<Either<Failure, (TicketDetail, String)>> Function() call) async {
    emit(TicketState(detail: state.detail, busy: true));
    final r = await call();
    final result = r.fold((f) => (false, f.message), (ok) => (true, ok.$2));
    if (isClosed) return result;
    _token++;
    emit(TicketState(detail: r.fold((_) => state.detail, (ok) => ok.$1)));
    // Refused, for example because support finished the ticket meanwhile: show how it stands now.
    if (!result.$1) await load();
    return result;
  }
}
