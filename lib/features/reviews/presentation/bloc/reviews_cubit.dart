import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/reviews_repository.dart';
import '../../domain/entities/product_review.dart';

class ReviewsState extends Equatable {
  const ReviewsState({
    this.products = const [],
    this.loading = true,
    this.loadingMore = false,
    this.page = 1,
    this.lastPage = 1,
    this.error,
    this.openId,
    this.opened,
    this.openError,
  });

  final List<ReviewedProduct> products;
  final bool loading;
  final bool loadingMore;
  final int page;
  final int lastPage;
  final String? error;

  /// The product whose reviews are shown. [opened] and [openError] are both null while they load.
  final int? openId;
  final ProductReviews? opened;
  final String? openError;

  bool get hasMore => page < lastPage;

  /// The same list with another product open (or none).
  ReviewsState withOpen(int? id, {ProductReviews? reviews, String? error}) => ReviewsState(
        products: products,
        loading: loading,
        loadingMore: loadingMore,
        page: page,
        lastPage: lastPage,
        error: this.error,
        openId: id,
        opened: reviews,
        openError: error,
      );

  /// Another state of the list; the open product stays open.
  ReviewsState withList({
    List<ReviewedProduct>? products,
    bool loading = false,
    bool loadingMore = false,
    int? page,
    int? lastPage,
    String? error,
  }) =>
      ReviewsState(
        products: products ?? this.products,
        loading: loading,
        loadingMore: loadingMore,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        error: error,
        openId: openId,
        opened: opened,
        openError: openError,
      );

  @override
  List<Object?> get props => [products, loading, loadingMore, page, lastPage, error, openId, opened, openError];
}

/// The Product Reviews page: products with reviews, page by page, and the reviews of the opened one.
class ReviewsCubit extends Cubit<ReviewsState> {
  ReviewsCubit(this._repo) : super(const ReviewsState());
  final ReviewsRepository _repo;

  int _token = 0;

  /// Loads page 1 again; the rows stay on screen until the answer is here.
  Future<void> refresh() async {
    emit(state.withList(loading: true).withOpen(null));
    await _load(1);
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.withList(loadingMore: true));
    await _load(state.page + 1);
  }

  /// Opens a product's reviews, or closes them when they are open.
  Future<void> toggle(int id) async {
    if (state.openId == id) return emit(state.withOpen(null));
    await open(id);
  }

  Future<void> open(int id) async {
    emit(state.withOpen(id));
    final r = await _repo.reviewsOf(id);
    if (isClosed || state.openId != id) return; // closed, or another one was opened meanwhile
    r.fold(
      (f) => emit(state.withOpen(id, error: f.message)),
      (reviews) => emit(state.withOpen(id, reviews: reviews)),
    );
  }

  Future<void> _load(int page) async {
    final mine = ++_token;
    final r = await _repo.products(page: page);
    if (mine != _token || isClosed) return;
    r.fold(
      (f) => emit(state.withList(error: f.message)),
      (p) => emit(state.withList(
        products: [if (page > 1) ...state.products, ...p.products],
        page: p.page,
        lastPage: p.lastPage,
      )),
    );
  }
}
