import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/inventory_repository.dart';
import '../../domain/entities/inventory_item.dart';

/// Sort choices: the API key (null = the usual order) and what the sheet says.
const List<(String?, String)> kInventorySorts = [
  (null, 'Default'),
  ('qty_asc', 'Quantity: low to high'),
  ('qty_desc', 'Quantity: high to low'),
];

class InventoryState extends Equatable {
  const InventoryState({
    this.items = const [],
    this.total = 0,
    this.counts = const {},
    this.query = '',
    this.status,
    this.sort = 0,
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.error,
  });

  final List<InventoryItem> items;
  final int total;
  final Map<StockStatus, int> counts;
  final String query;

  /// Null = every variant.
  final StockStatus? status;

  /// Index in [kInventorySorts].
  final int sort;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String? error;

  bool get hasMore => page < lastPage;

  @override
  List<Object?> get props => [items, total, counts, query, status, sort, loading, loadingMore, page, lastPage, error];
}

/// The Inventory page: search, stock filter, order and pages, all done by the server.
class InventoryCubit extends Cubit<InventoryState> {
  InventoryCubit(this._repo) : super(const InventoryState());
  final InventoryRepository _repo;

  Timer? _debounce;
  int _token = 0;

  Future<void> refresh() => _reload();

  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _reload(query: query));
  }

  void filter(StockStatus? status) {
    if (status != state.status) _reload(status: () => status);
  }

  void sort(int sort) {
    if (sort != state.sort) _reload(sort: sort);
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    _show(loadingMore: true);
    await _load(state.page + 1);
  }

  /// Loads page 1. Changing what is listed clears the rows; a plain refresh keeps them until the answer is here.
  Future<void> _reload({String? query, StockStatus? Function()? status, int? sort}) {
    final changed = query != null || status != null || sort != null;
    emit(InventoryState(
      items: changed ? const [] : state.items,
      total: state.total,
      counts: state.counts,
      query: query ?? state.query,
      status: status == null ? state.status : status(),
      sort: sort ?? state.sort,
    ));
    return _load(1);
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(
      search: state.query,
      status: state.status,
      sort: kInventorySorts[state.sort].$1,
      page: page,
    );
    if (mine != _token || isClosed) return;
    r.fold((f) => _show(error: f.message), (p) => _show(result: p));
  }

  void _show({InventoryPageData? result, bool loadingMore = false, String? error}) {
    emit(InventoryState(
      items: result == null ? state.items : [if (result.page > 1) ...state.items, ...result.items],
      total: result?.total ?? state.total,
      counts: result?.counts ?? state.counts,
      query: state.query,
      status: state.status,
      sort: state.sort,
      loading: false,
      loadingMore: loadingMore,
      page: result?.page ?? state.page,
      lastPage: result?.lastPage ?? state.lastPage,
      error: error,
    ));
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
