import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../data/repositories/orders_repository.dart';
import '../../domain/entities/vendor_order.dart';

class OrdersState extends Equatable {
  const OrdersState({
    this.tab = OrderStatus.received,
    this.orders = const [],
    this.counts = const {},
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.query = '',
    this.delivery = 'all',
    this.date = '',
    this.sort = '',
    this.error,
  });

  final OrderStatus tab;
  final List<VendorOrder> orders;
  final Map<OrderStatus, int> counts;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String query;

  /// Filter sheet choices: delivery all|standard|quick, date ''|today|yesterday|7d|month, sort ''|oldest|amount_high|amount_low.
  final String delivery;
  final String date;
  final String sort;
  bool get filtered => delivery != 'all' || date.isNotEmpty || sort.isNotEmpty;

  /// Why the list could not load (shown with a Retry button); null when fine.
  final String? error;

  bool get hasMore => page < lastPage;
  int countOf(OrderStatus s) => counts[s] ?? 0;

  OrdersState copyWith({
    OrderStatus? tab,
    List<VendorOrder>? orders,
    Map<OrderStatus, int>? counts,
    bool? loading,
    bool? loadingMore,
    int? page,
    int? lastPage,
    String? query,
    String? delivery,
    String? date,
    String? sort,
    String? error,
    bool clearError = false,
  }) =>
      OrdersState(
        tab: tab ?? this.tab,
        orders: orders ?? this.orders,
        counts: counts ?? this.counts,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        query: query ?? this.query,
        delivery: delivery ?? this.delivery,
        date: date ?? this.date,
        sort: sort ?? this.sort,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [tab, orders, counts, loading, loadingMore, page, lastPage, query, delivery, date, sort, error];
}

/// The dashboard's order management: tab counts, the list of one tab (searchable, paged), and the
/// accept / reject / ready-to-ship actions. Every action answers with an error message, or null on success.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repo) : super(const OrdersState());
  final OrdersRepository _repo;

  Timer? _debounce;
  int _token = 0; // drops answers of a list request that a newer one replaced

  Future<void> start() => refresh();

  /// Counts and page 1 of the current tab.
  Future<void> refresh() async {
    emit(state.copyWith(loading: true, clearError: true));
    await Future.wait([_loadCounts(), _loadPage(1)]);
  }

  void selectTab(OrderStatus tab) {
    if (tab == state.tab) return;
    emit(state.copyWith(tab: tab, orders: const [], loading: true, page: 1, lastPage: 1, clearError: true));
    _loadPage(1);
  }

  /// Applies the filter sheet (the server filters, so counts and paging stay right).
  void applyFilters({required String delivery, required String date, required String sort}) {
    emit(state.copyWith(delivery: delivery, date: date, sort: sort, orders: const [], loading: true, page: 1, lastPage: 1, clearError: true));
    Future.wait([_loadCounts(), _loadPage(1)]);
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
    final r = await _repo.counts(delivery: state.delivery);
    r.fold((_) {}, (c) => emit(state.copyWith(counts: c)));
  }

  Future<void> _loadPage(int page) async {
    final mine = ++_token;
    final r = await _repo.list(
      status: state.tab,
      search: state.query,
      page: page,
      delivery: state.delivery,
      date: state.date,
      sort: state.sort,
    );
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        loading: false,
        loadingMore: false,
        orders: page == 1 ? p.orders : [...state.orders, ...p.orders],
        page: p.page,
        lastPage: p.lastPage,
        clearError: true,
      )),
    );
  }

  Future<String?> accept(VendorOrder o) => _act(() => _repo.accept(o.id));

  Future<String?> reject(VendorOrder o) => _act(() => _repo.reject(o.id));

  /// A standard order needs its packing photos first (the QR is optional); a quick order is just confirmed.
  Future<String?> readyToShip(VendorOrder o, {List<String> imagePaths = const [], String? qr}) async {
    if (!o.isQuick) {
      if (imagePaths.isNotEmpty) {
        final up = await _repo.uploadImages(o.id, imagePaths);
        final err = up.fold((f) => f.message, (_) => null);
        if (err != null) return err;
      }
      if (qr != null && qr.trim().isNotEmpty) {
        final q = await _repo.assignQr(o.id, qr.trim());
        final err = q.fold((f) => f.message, (_) => null);
        if (err != null) return err;
      }
    }
    return _act(() => _repo.readyToShip(o.id));
  }

  /// Runs an action, then refreshes the counts and the list (the order moves to another tab).
  Future<String?> _act(ResultVoid Function() call) async {
    final Either<Failure, void> r = await call();
    final err = r.fold<String?>((f) => f.message, (_) => null);
    if (err == null) await refresh();
    return err;
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
