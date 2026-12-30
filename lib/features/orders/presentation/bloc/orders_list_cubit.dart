import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../dashboard/data/datasources/orders_remote_datasource.dart';
import '../../../dashboard/data/repositories/orders_repository.dart';
import '../../../dashboard/domain/entities/vendor_order.dart';

/// Status filters of the Orders page, in the web panel's order: the API key and what the button says.
const List<(String, String)> kOrderFilters = [
  ('all', 'All'),
  ('received', 'Received'),
  ('accepted', 'Accepted'),
  ('ready', 'Ready to Ship'),
  ('on_the_way', 'On the Way'),
  ('delivered', 'Delivered'),
  ('cancelled', 'Cancelled'),
];

class OrdersListState extends Equatable {
  const OrdersListState({
    this.quick = false,
    this.status = 'all',
    this.query = '',
    this.orders = const [],
    this.counts = const OrderCounts(byStatus: {}, standard: 0, quick: 0),
    this.total = 0,
    this.youGet = 0,
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.error,
  });

  final bool quick; // Standard (false) or Quick delivery tab
  final String status;
  final String query;
  final List<VendorOrder> orders;
  final OrderCounts counts;
  final int total;
  final double youGet;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String? error;

  bool get hasMore => page < lastPage;
  String get delivery => quick ? 'quick' : 'standard';

  OrdersListState copyWith({
    bool? quick,
    String? status,
    String? query,
    List<VendorOrder>? orders,
    OrderCounts? counts,
    int? total,
    double? youGet,
    bool? loading,
    bool? loadingMore,
    int? page,
    int? lastPage,
    String? error,
    bool clearError = false,
  }) =>
      OrdersListState(
        quick: quick ?? this.quick,
        status: status ?? this.status,
        query: query ?? this.query,
        orders: orders ?? this.orders,
        counts: counts ?? this.counts,
        total: total ?? this.total,
        youGet: youGet ?? this.youGet,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [quick, status, query, orders, counts, total, youGet, loading, loadingMore, page, lastPage, error];
}

/// The Orders page: Standard / Quick delivery, then a status filter and a search, like the web Orders page.
class OrdersListCubit extends Cubit<OrdersListState> {
  OrdersListCubit(this._repo) : super(const OrdersListState());
  final OrdersRepository _repo;

  Timer? _debounce;
  int _token = 0;

  /// [status] opens the page on one of the [kOrderFilters]; anything else shows all orders.
  Future<void> start({String? status}) {
    if (kOrderFilters.any((f) => f.$1 == status)) emit(state.copyWith(status: status));
    return refresh();
  }

  Future<void> refresh() async {
    emit(state.copyWith(loading: true, clearError: true));
    await Future.wait([_loadCounts(), _loadPage(1)]);
  }

  void setQuick(bool quick) {
    if (quick == state.quick) return;
    emit(state.copyWith(quick: quick, orders: const [], loading: true, page: 1, lastPage: 1, clearError: true));
    Future.wait([_loadCounts(), _loadPage(1)]);
  }

  void setStatus(String status) {
    if (status == state.status) return;
    emit(state.copyWith(status: status, orders: const [], loading: true, page: 1, lastPage: 1, clearError: true));
    _loadPage(1);
  }

  void search(String query) {
    _debounce?.cancel();
    emit(state.copyWith(query: query));
    _debounce = Timer(const Duration(milliseconds: 400), () {
      emit(state.copyWith(loading: true, clearError: true));
      _loadPage(1);
    });
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _loadPage(state.page + 1);
  }

  Future<void> _loadCounts() async {
    final r = await _repo.fullCounts(delivery: state.delivery);
    r.fold((_) {}, (c) => emit(state.copyWith(counts: c)));
  }

  Future<void> _loadPage(int page) async {
    final mine = ++_token;
    final r = await _repo.listByKey(status: state.status, search: state.query, page: page, delivery: state.delivery);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        loading: false,
        loadingMore: false,
        orders: page == 1 ? p.orders : [...state.orders, ...p.orders],
        page: p.page,
        lastPage: p.lastPage,
        total: p.total,
        youGet: p.youGet,
        clearError: true,
      )),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
