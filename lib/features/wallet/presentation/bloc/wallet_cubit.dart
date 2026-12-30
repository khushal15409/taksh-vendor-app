import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/wallet_repository.dart';
import '../../domain/entities/wallet_entry.dart';

class WalletState extends Equatable {
  const WalletState({
    this.list = WalletList.pending,
    this.filter = const WalletFilter(range: WalletRange.all),
    this.data,
    this.items = const [],
    this.loading = true,
    this.loadingMore = false,
    this.error,
  });

  final WalletList list;
  final WalletFilter filter;

  /// The last answer: sums, counts, months and paging. Null until the first one is here.
  final WalletPageData? data;

  /// The rows of every page loaded so far.
  final List<WalletEntry> items;
  final bool loading;
  final bool loadingMore;
  final String? error;

  bool get hasMore => data != null && data!.page < data!.lastPage;

  /// The web panel's "filtered": a quick date pick alone does not count.
  bool get filtered =>
      filter.search.trim().isNotEmpty ||
      filter.type != null ||
      filter.status != null ||
      filter.range == WalletRange.custom;

  WalletState copyWith({
    WalletList? list,
    WalletFilter? filter,
    WalletPageData? data,
    List<WalletEntry>? items,
    bool? loading,
    bool? loadingMore,
    String? error,
  }) =>
      WalletState(
        list: list ?? this.list,
        filter: filter ?? this.filter,
        data: data ?? this.data,
        items: items ?? this.items,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props => [list, filter, data, items, loading, loadingMore, error];
}

/// The Wallet page: which list, its filters and pages (all done by the server), and asking for a withdrawal.
class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._repo) : super(const WalletState());
  final WalletRepository _repo;

  Timer? _debounce;
  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() {
    emit(state.copyWith(loading: true, loadingMore: false));
    return _load(1);
  }

  /// Another list drops the filters: each one has its own default dates.
  Future<void> show(WalletList list, {WalletRange? range, String? status}) =>
      _reload(list, WalletFilter(range: range ?? list.defaultRange, status: status));

  /// Orders / Other under Paid: the dates stay, the rest is dropped.
  void showSub(WalletList list) {
    final f = state.filter;
    if (list != state.list) _reload(list, WalletFilter(range: f.range, from: f.from, to: f.to));
  }

  /// The filter sheet's choice; the search is the one in the box now.
  Future<void> apply(WalletFilter filter) => _reload(state.list, filter.withSearch(state.filter.search));

  Future<void> clearFilters() => show(state.list);

  void search(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _reload(state.list, state.filter.withSearch(text)));
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _load(state.data!.page + 1);
  }

  /// (sent, message). A sent request then shows in Withdrawals, like on the web.
  Future<(bool, String)> withdraw(String amount, String note) async {
    final r = await _repo.withdraw(amount, note);
    return r.fold((f) {
      // It may have arrived although the answer did not, so the sums are read again.
      if (!isClosed) unawaited(refresh());
      return (false, f.message);
    }, (message) {
      if (!isClosed) unawaited(show(WalletList.withdrawals));
      return (true, message);
    });
  }

  /// Something else is listed now, so the old rows go.
  Future<void> _reload(WalletList list, WalletFilter filter) {
    _debounce?.cancel();
    emit(state.copyWith(list: list, filter: filter, items: const [], loading: true, loadingMore: false));
    return _load(1);
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(state.list, state.filter, page: page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        data: p,
        items: [if (page > 1) ...state.items, ...p.items],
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
