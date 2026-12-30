import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../data/repositories/supplies_repository.dart';
import '../../domain/entities/supply.dart';

class SuppliesState extends Equatable {
  const SuppliesState({
    this.stockTab = false,
    this.stage = SupplyStage.waiting,
    this.query = '',
    this.from,
    this.to,
    this.requests = const [],
    this.counts = const {},
    this.stock = const [],
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.error,
  });

  /// "What I hold" (true) or "My requests" (false). Loading, pages and error are about the open one.
  final bool stockTab;
  final SupplyStage stage;
  final String query;
  final DateTime? from;
  final DateTime? to;
  final List<SupplyRequest> requests;
  final Map<SupplyStage, int> counts;
  final List<StockRow> stock;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String? error;

  bool get hasMore => page < lastPage;
  bool get isEmpty => stockTab ? stock.isEmpty : requests.isEmpty;

  SuppliesState copyWith({
    bool? stockTab,
    SupplyStage? stage,
    String? query,
    DateTime? Function()? from,
    DateTime? Function()? to,
    List<SupplyRequest>? requests,
    Map<SupplyStage, int>? counts,
    List<StockRow>? stock,
    bool? loading,
    bool? loadingMore,
    int? page,
    int? lastPage,
    String? error,
  }) =>
      SuppliesState(
        stockTab: stockTab ?? this.stockTab,
        stage: stage ?? this.stage,
        query: query ?? this.query,
        from: from == null ? this.from : from(),
        to: to == null ? this.to : to(),
        requests: requests ?? this.requests,
        counts: counts ?? this.counts,
        stock: stock ?? this.stock,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props =>
      [stockTab, stage, query, from, to, requests, counts, stock, loading, loadingMore, page, lastPage, error];
}

/// The Supplies page: requests to admin (tabs, search, dates, pages) and the shop's own stock of them.
/// The actions answer with (worked, message to show).
class SuppliesCubit extends Cubit<SuppliesState> {
  SuppliesCubit(this._repo) : super(const SuppliesState());
  final SuppliesRepository _repo;

  Timer? _debounce;
  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() {
    emit(state.copyWith(loading: true, loadingMore: false));
    return _load(1);
  }

  void showStock(bool stock) {
    if (stock != state.stockTab) _reload(state.copyWith(stockTab: stock));
  }

  void showStage(SupplyStage stage) {
    if (stage != state.stage) _reload(state.copyWith(stage: stage));
  }

  void setDates({DateTime? from, DateTime? to}) => _reload(state.copyWith(from: () => from, to: () => to));

  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _reload(state.copyWith(query: query)));
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _load(state.page + 1);
  }

  Future<(bool, String)> send(List<NewSupplyLine> lines, {String? slipPath}) async {
    final r = await _repo.send(lines: lines, slipPath: slipPath);
    return r.fold((f) => (false, f.message), (message) {
      // The new request is on top of the Waiting tab.
      if (!isClosed) _reload(state.copyWith(stockTab: false, stage: SupplyStage.waiting));
      return (true, message);
    });
  }

  Future<(bool, String)> markReceived(int id) async {
    final r = await _repo.markReceived(id);
    if (!isClosed) refresh(); // also when refused: the request has moved on
    return r.fold((f) => (false, f.message), (message) => (true, message));
  }

  Future<(bool, String)> addMessage(int id, String text) async {
    final r = await _repo.addMessage(id, text);
    return r.fold((f) => (false, f.message), (message) {
      if (!isClosed) {
        final sent = SupplyMessage(from: 'vendor', text: text);
        emit(state.copyWith(requests: [for (final q in state.requests) q.id == id ? q.withMessage(sent) : q]));
      }
      return (true, message);
    });
  }

  /// Something else is listed now, so the old rows go.
  Future<void> _reload(SuppliesState next) {
    emit(next.copyWith(requests: const [], stock: const [], loading: true, loadingMore: false, page: 1, lastPage: 1));
    return _load(1);
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final stale = (() => mine != _token || isClosed);
    if (state.stockTab) {
      final r = await _repo.stock(page: page);
      if (stale()) return;
      r.fold(
        _failed,
        (p) => emit(state.copyWith(
          stock: [if (page > 1) ...state.stock, ...p.rows],
          page: p.page,
          lastPage: p.lastPage,
          loading: false,
          loadingMore: false,
        )),
      );
      return;
    }
    final r = await _repo.requests(stage: state.stage, search: state.query, from: state.from, to: state.to, page: page);
    if (stale()) return;
    r.fold(
      _failed,
      (p) => emit(state.copyWith(
        requests: [if (page > 1) ...state.requests, ...p.requests],
        counts: p.counts,
        page: p.page,
        lastPage: p.lastPage,
        loading: false,
        loadingMore: false,
      )),
    );
  }

  void _failed(Failure failure) =>
      emit(state.copyWith(loading: false, loadingMore: false, error: failure.message));

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
