import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/typedef.dart';

class LoadState<T> extends Equatable {
  const LoadState({this.data, this.error});

  /// The last answer; kept while refreshing and when a refresh fails.
  final T? data;
  final String? error;

  @override
  List<Object?> get props => [data, error];
}

/// Loads one thing from the server, and again on pull to refresh.
class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit(this._fetch) : super(LoadState<T>());
  final ResultFuture<T> Function() _fetch;

  Future<void> load() async {
    emit(LoadState(data: state.data));
    final r = await _fetch();
    if (isClosed) return;
    r.fold(
      (f) => emit(LoadState(data: state.data, error: f.message)),
      (d) => emit(LoadState(data: d)),
    );
  }
}
