import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/support_repository.dart';
import '../../domain/entities/ticket.dart';

class TicketsState extends Equatable {
  const TicketsState({
    this.filter = TicketFilter.all,
    this.query = '',
    this.category = '',
    this.items = const [],
    this.counts = const {},
    this.categories = const [],
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.error,
  });

  final TicketFilter filter;
  final String query;

  /// A category's key, or empty for all.
  final String category;
  final List<Ticket> items;
  final Map<TicketFilter, int> counts;
  final List<TicketCategory> categories;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String? error;

  bool get hasMore => page < lastPage;

  TicketsState copyWith({
    TicketFilter? filter,
    String? query,
    String? category,
    List<Ticket>? items,
    Map<TicketFilter, int>? counts,
    List<TicketCategory>? categories,
    bool? loading,
    bool? loadingMore,
    int? page,
    int? lastPage,
    String? error,
  }) =>
      TicketsState(
        filter: filter ?? this.filter,
        query: query ?? this.query,
        category: category ?? this.category,
        items: items ?? this.items,
        counts: counts ?? this.counts,
        categories: categories ?? this.categories,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props =>
      [filter, query, category, items, counts, categories, loading, loadingMore, page, lastPage, error];
}

/// The ticket list: tab, search, category and pages, all done by the server.
class TicketsCubit extends Cubit<TicketsState> {
  TicketsCubit(this._repo) : super(const TicketsState()) {
    _changes = _repo.changes.listen((_) => refresh());
  }
  final SupportRepository _repo;

  late final StreamSubscription<void> _changes;
  Timer? _debounce;
  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() {
    emit(state.copyWith(loading: true, loadingMore: false));
    return _load(1);
  }

  void show(TicketFilter filter) {
    if (filter != state.filter) _reload(state.copyWith(filter: filter));
  }

  void showCategory(String category) {
    if (category != state.category) _reload(state.copyWith(category: category));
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
  Future<void> _reload(TicketsState next) {
    emit(next.copyWith(items: const [], loading: true, loadingMore: false, page: 1, lastPage: 1));
    return _load(1);
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(filter: state.filter, search: state.query, category: state.category, page: page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        items: [if (page > 1) ...state.items, ...p.items],
        counts: p.counts,
        categories: p.categories,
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
    _changes.cancel();
    return super.close();
  }
}
