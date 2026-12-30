import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../auth/domain/entities/registration.dart' show PickedDoc;
import '../../data/repositories/support_repository.dart';
import '../../domain/entities/ticket.dart';

class TicketFormState extends Equatable {
  const TicketFormState({this.options, this.error, this.sending = false, this.fieldErrors = const {}});

  /// Null until loaded; [error] says why when loading failed.
  final TicketFormOptions? options;
  final String? error;
  final bool sending;

  /// What the server said about each field of a refused ticket.
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [options, error, sending, fieldErrors];
}

/// Raising a ticket, about one order when it was opened from one.
class TicketFormCubit extends Cubit<TicketFormState> {
  TicketFormCubit(this._repo, this._orderId) : super(const TicketFormState());
  final SupportRepository _repo;
  final String? _orderId;

  Future<void> load() async {
    emit(const TicketFormState());
    final r = await _repo.options(_orderId);
    if (isClosed) return;
    emit(r.fold((f) => TicketFormState(error: f.message), (o) => TicketFormState(options: o)));
  }

  /// (the new ticket's id or null, message).
  Future<(int?, String)> send({
    required String subject,
    required String category,
    required String message,
    PickedDoc? file,
  }) async {
    final order = state.options?.order;
    emit(TicketFormState(options: state.options, sending: true));
    final r = await _repo.create({
      'subject': subject,
      'category': category,
      'message': message,
      if (order != null) 'order_id': '${order.id}',
    }, file);
    if (!isClosed) {
      emit(TicketFormState(
        options: state.options,
        fieldErrors: r.fold((f) => f is ValidationFailure ? f.fieldErrors : const {}, (_) => const {}),
      ));
    }
    return r.fold((f) => (null, f.message), (ok) => (ok.$1, ok.$2));
  }
}
