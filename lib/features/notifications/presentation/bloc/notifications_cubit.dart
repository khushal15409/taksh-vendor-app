import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/notifications_remote_datasource.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../domain/entities/vendor_notification.dart';
import 'unread_cubit.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.filter = NotificationFilter.all,
    this.query = '',
    this.oldestFirst = false,
    this.items = const [],
    this.counts = const {},
    this.total = 0,
    this.loading = true,
    this.loadingMore = false,
    this.busy = const {},
    this.markingAll = false,
    this.error,
  });

  final NotificationFilter filter;
  final String query;
  final bool oldestFirst;
  final List<VendorNotification> items;
  final NotificationCounts counts;

  /// Of this tab and search, over all pages.
  final int total;
  final bool loading;
  final bool loadingMore;

  /// Ids being marked as read.
  final Set<int> busy;
  final bool markingAll;
  final String? error;

  bool get hasMore => items.length < total;
  int get unread => counts[NotificationFilter.unread] ?? 0;

  NotificationsState copyWith({
    NotificationFilter? filter,
    String? query,
    bool? oldestFirst,
    List<VendorNotification>? items,
    NotificationCounts? counts,
    int? total,
    bool? loading,
    bool? loadingMore,
    Set<int>? busy,
    bool? markingAll,
    String? error,
  }) =>
      NotificationsState(
        filter: filter ?? this.filter,
        query: query ?? this.query,
        oldestFirst: oldestFirst ?? this.oldestFirst,
        items: items ?? this.items,
        counts: counts ?? this.counts,
        total: total ?? this.total,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        busy: busy ?? this.busy,
        markingAll: markingAll ?? this.markingAll,
        error: error, // every change clears the last error unless it brings a new one
      );

  @override
  List<Object?> get props =>
      [filter, query, oldestFirst, items, counts, total, loading, loadingMore, busy, markingAll, error];
}

/// The notification list: tab, search, order and pages (all done by the server), and marking as read.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repo, this._unread) : super(const NotificationsState());
  final NotificationsRepository _repo;
  final UnreadCubit _unread;

  Timer? _debounce;
  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() {
    emit(state.copyWith(loading: true, loadingMore: false));
    return _load(1);
  }

  void show(NotificationFilter filter) {
    if (filter != state.filter) _reload(state.copyWith(filter: filter));
  }

  void sort({required bool oldestFirst}) {
    if (oldestFirst != state.oldestFirst) _reload(state.copyWith(oldestFirst: oldestFirst));
  }

  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _reload(state.copyWith(query: query)));
  }

  /// The page after what is on screen. On the Unread tab rows leave as they are read, here and on the
  /// server alike, so the page is worked out from the rows left and may repeat some of them.
  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || state.busy.isNotEmpty || state.markingAll || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    await _load(state.items.length ~/ NotificationsRemoteDataSource.perPage + 1);
  }

  /// Returns why it failed, if it did.
  Future<String?> markRead(int id) async {
    if (state.busy.contains(id)) return null;
    emit(state.copyWith(busy: {...state.busy, id}));
    final r = await _repo.markRead(id);
    if (isClosed) {
      r.fold((_) {}, _tellBar);
      return null;
    }
    final busy = {...state.busy}..remove(id);
    return r.fold((f) {
      emit(state.copyWith(busy: busy));
      return f.message;
    }, (counts) {
      _tellBar(counts);
      final leaves = state.filter == NotificationFilter.unread && state.items.any((n) => n.id == id);
      emit(state.copyWith(
        busy: busy,
        counts: counts,
        items: [
          for (final n in state.items)
            if (n.id != id) n else if (!leaves) n.markRead(),
        ],
        total: leaves ? state.total - 1 : state.total,
      ));
      _reloadIfStale();
      return null;
    });
  }

  /// Returns the server's message, or why it failed.
  Future<String?> markAllRead() async {
    if (state.markingAll) return null;
    emit(state.copyWith(markingAll: true));
    final r = await _repo.markAllRead();
    if (isClosed) {
      r.fold((_) {}, (ok) => _tellBar(ok.$1));
      return null;
    }
    return r.fold((f) {
      emit(state.copyWith(markingAll: false));
      return f.message;
    }, (ok) {
      _tellBar(ok.$1);
      final empty = state.filter == NotificationFilter.unread;
      emit(state.copyWith(
        markingAll: false,
        counts: ok.$1,
        items: empty ? const [] : [for (final n in state.items) n.markRead()],
        total: empty ? 0 : state.total,
      ));
      _reloadIfStale();
      return ok.$2;
    });
  }

  void _tellBar(NotificationCounts counts) => _unread.set(counts[NotificationFilter.unread] ?? 0);

  /// An answer asked for before something was marked may still show it as unread, so it is not used:
  /// page 1 is asked again, a further page when the vendor scrolls on.
  /// Page 1 also when the rows on screen are used up while the server has more.
  void _reloadIfStale() {
    if (state.loading || (state.items.isEmpty && state.hasMore)) {
      refresh();
    } else if (state.loadingMore) {
      _token++;
      emit(state.copyWith(loadingMore: false));
    }
  }

  /// Something else is listed now, so the old rows go.
  Future<void> _reload(NotificationsState next) {
    emit(next.copyWith(items: const [], total: 0, loading: true, loadingMore: false));
    return _load(1);
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.list(filter: state.filter, search: state.query, oldestFirst: state.oldestFirst, page: page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, loadingMore: false, error: f.message)),
      (p) {
        _tellBar(p.counts);
        final have = {if (page > 1) for (final n in state.items) n.id};
        final fresh = [for (final n in p.items) if (!have.contains(n.id)) n];
        final items = [if (page > 1) ...state.items, ...fresh];
        emit(state.copyWith(
          items: items,
          counts: p.counts,
          // Nothing new although the server counts more: they arrived above; a refresh shows them.
          total: fresh.isEmpty ? items.length : p.total,
          loading: false,
          loadingMore: false,
        ));
      },
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
