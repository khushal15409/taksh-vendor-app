import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/attributes_repository.dart';
import '../../domain/entities/product_attribute.dart';

class AttributesState extends Equatable {
  const AttributesState({
    this.items = const [],
    this.query = '',
    this.descending = false,
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.total = 0,
    this.error,
  });
  final List<ProductAttribute> items;
  final String query;
  final bool descending;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final int total;
  final String? error;

  bool get hasMore => page < lastPage;

  AttributesState copyWith({
    List<ProductAttribute>? items,
    String? query,
    bool? descending,
    bool? loading,
    bool? loadingMore,
    int? page,
    int? lastPage,
    int? total,
    String? error,
  }) =>
      AttributesState(
        items: items ?? this.items,
        query: query ?? this.query,
        descending: descending ?? this.descending,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        total: total ?? this.total,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props => [items, query, descending, loading, loadingMore, page, lastPage, total, error];
}

/// The Attributes list: search, name order and pages, all done by the server.
class AttributesCubit extends Cubit<AttributesState> {
  AttributesCubit(this._repo) : super(const AttributesState());
  final AttributesRepository _repo;

  Timer? _debounce;
  int _token = 0;

  Future<void> refresh() {
    emit(state.copyWith(loading: true, loadingMore: false));
    return _load(1);
  }

  void search(String query) {
    _debounce?.cancel();
    emit(state.copyWith(query: query));
    _debounce = Timer(const Duration(milliseconds: 400), refresh);
  }

  void sort({required bool descending}) {
    if (descending == state.descending) return;
    emit(state.copyWith(descending: descending));
    refresh();
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _load(state.page + 1);
  }

  /// Deletes, then reloads. The server refuses an attribute that products use and says so.
  Future<({bool ok, String message})> delete(ProductAttribute a) async {
    final r = await _repo.delete(a.id);
    return r.fold((f) => (ok: false, message: f.message), (message) {
      if (!isClosed) refresh();
      return (ok: true, message: message);
    });
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(search: state.query, descending: state.descending, page: page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        loading: false,
        loadingMore: false,
        items: page == 1 ? p.items : [...state.items, ...p.items],
        page: p.page,
        lastPage: p.lastPage,
        total: p.total,
      )),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
