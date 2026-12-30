import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/returns_repository.dart';
import '../../domain/entities/return_order.dart';

class ReturnsState extends Equatable {
  const ReturnsState({
    this.tab = ReturnTab.onTheWay,
    this.query = '',
    this.byCharge = false,
    this.items = const [],
    this.counts = const {},
    this.charge = 0,
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.error,
  });

  final ReturnTab tab;
  final String query;

  /// Biggest return charge first; otherwise the newest approval first.
  final bool byCharge;
  final List<ReturnOrder> items;
  final Map<ReturnTab, int> counts;
  final double charge;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String? error;

  bool get hasMore => page < lastPage;

  ReturnsState copyWith({
    ReturnTab? tab,
    String? query,
    bool? byCharge,
    List<ReturnOrder>? items,
    Map<ReturnTab, int>? counts,
    double? charge,
    bool? loading,
    bool? loadingMore,
    int? page,
    int? lastPage,
    String? error,
  }) =>
      ReturnsState(
        tab: tab ?? this.tab,
        query: query ?? this.query,
        byCharge: byCharge ?? this.byCharge,
        items: items ?? this.items,
        counts: counts ?? this.counts,
        charge: charge ?? this.charge,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props =>
      [tab, query, byCharge, items, counts, charge, loading, loadingMore, page, lastPage, error];
}

/// The Return Orders list: tab, search, order and pages, all done by the server.
class ReturnsCubit extends Cubit<ReturnsState> {
  ReturnsCubit(this._repo) : super(const ReturnsState());
  final ReturnsRepository _repo;

  Timer? _debounce;
  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() {
    emit(state.copyWith(loading: true, loadingMore: false));
    return _load(1);
  }

  void showTab(ReturnTab tab) {
    // The charge belongs to the tab, so the other tab's amount is not kept.
    if (tab != state.tab) _reload(state.copyWith(tab: tab, charge: 0));
  }

  void sort({required bool byCharge}) {
    if (byCharge != state.byCharge) _reload(state.copyWith(byCharge: byCharge));
  }

  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _reload(state.copyWith(query: query)));
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _load(state.page + 1);
  }

  /// Something else is listed now, so the old rows go.
  Future<void> _reload(ReturnsState next) {
    emit(next.copyWith(items: const [], loading: true, loadingMore: false, page: 1, lastPage: 1));
    return _load(1);
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(tab: state.tab, search: state.query, byCharge: state.byCharge, page: page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        items: [if (page > 1) ...state.items, ...p.items],
        counts: p.counts,
        charge: p.charge,
        page: p.page,
        lastPage: p.lastPage,
        loading: false,
        loadingMore: false,
      )),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
