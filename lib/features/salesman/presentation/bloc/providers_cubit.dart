import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/provider_repository.dart';

class ProvidersState extends Equatable {
  const ProvidersState({
    this.filter = const ProviderFilter(),
    this.items = const [],
    this.services = const [],
    this.total = 0,
    this.page = 1,
    this.lastPage = 1,
    this.loading = true,
    this.loadingMore = false,
    this.busy = const {},
    this.error,
  });

  final ProviderFilter filter;
  final List<ServiceProvider> items;

  /// Every service, for the filter.
  final List<ProviderOption> services;
  final int total;
  final int page;
  final int lastPage;
  final bool loading;
  final bool loadingMore;

  /// Providers being switched or deleted.
  final Set<int> busy;
  final String? error;

  bool get hasMore => page < lastPage;

  ProvidersState copyWith({
    ProviderFilter? filter,
    List<ServiceProvider>? items,
    List<ProviderOption>? services,
    int? total,
    int? page,
    int? lastPage,
    bool? loading,
    bool? loadingMore,
    Set<int>? busy,
    String? error,
  }) =>
      ProvidersState(
        filter: filter ?? this.filter,
        items: items ?? this.items,
        services: services ?? this.services,
        total: total ?? this.total,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        busy: busy ?? this.busy,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props => [filter, items, services, total, page, lastPage, loading, loadingMore, busy, error];
}

/// The salesman's service providers: search, filters and pages, all done by the server.
class ProvidersCubit extends Cubit<ProvidersState> {
  ProvidersCubit(this._repo) : super(const ProvidersState());
  final ProviderRepository _repo;

  Timer? _debounce;
  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() async {
    emit(state.copyWith(loading: true, loadingMore: false));
    await Future.wait([_load(1), if (state.services.isEmpty) _loadServices()]);
  }

  void search(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => show(state.filter.withSearch(text.trim())));
  }

  /// Lists something else, so the old rows go.
  Future<void> show(ProviderFilter filter) async {
    _debounce?.cancel();
    if (filter == state.filter) return;
    emit(state.copyWith(filter: filter, items: const [], loading: true, loadingMore: false, page: 1, lastPage: 1));
    await _load(1);
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _load(state.page + 1);
  }

  /// Answers with the message to show.
  Future<String> setActive(ServiceProvider p, {required bool active}) => _act(p, () async {
        final r = await _repo.setActive(p.id, active: active);
        if (r.isRight() && !isClosed) {
          if (state.filter.active != null) {
            await refresh(); // it no longer belongs on this list
          } else {
            emit(state.copyWith(items: [for (final x in state.items) x.id == p.id ? x.withActive(active) : x]));
          }
        }
        return r.fold((f) => f.message, (m) => m);
      });

  Future<String> delete(ServiceProvider p) => _act(p, () async {
        final r = await _repo.delete(p.id);
        if (r.isRight() && !isClosed) await refresh(); // the pages shift
        return r.fold((f) => f.message, (m) => m);
      });

  Future<String> _act(ServiceProvider p, Future<String> Function() work) async {
    emit(state.copyWith(busy: {...state.busy, p.id}));
    final message = await work();
    if (!isClosed) emit(state.copyWith(busy: {...state.busy}..remove(p.id)));
    return message;
  }

  /// Without them the filter only misses its services.
  Future<void> _loadServices() async {
    final r = await _repo.options();
    if (!isClosed) r.fold((_) {}, (o) => emit(state.copyWith(services: o.filterServices, error: state.error)));
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(state.filter, page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) => emit(state.copyWith(
        items: [if (page > 1) ...state.items, ...p.items],
        total: p.total,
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
