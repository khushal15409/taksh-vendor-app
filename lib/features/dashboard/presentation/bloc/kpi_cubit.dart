import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/kpi_repository.dart';
import '../../domain/entities/kpi_dashboard.dart';

class KpiState extends Equatable {
  const KpiState({this.data, this.loading = true, this.error});

  /// The last figures loaded; kept while refreshing and when a refresh fails.
  final KpiDashboard? data;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [data, loading, error];
}

class KpiCubit extends Cubit<KpiState> {
  KpiCubit(this._repo) : super(const KpiState());
  final KpiRepository _repo;

  Future<void> load() async {
    emit(KpiState(data: state.data));
    final r = await _repo.fetch();
    if (isClosed) return;
    r.fold(
      (f) => emit(KpiState(data: state.data, loading: false, error: f.message)),
      (d) => emit(KpiState(data: d, loading: false)),
    );
  }
}
