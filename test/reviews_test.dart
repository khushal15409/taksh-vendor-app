import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/reviews/di/reviews_di.dart';
import 'package:taksh_vendor/features/reviews/presentation/pages/reviews_page.dart';

/// Stands in for the server: answers like /api/vendor/app/reviews.
class _FakeApi implements ApiClient {
  bool offline = false;
  bool empty = false;

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    final page = query?['page'];
    final Object data = switch (path) {
      '/vendor/app/reviews' => {
          'products': [
            if (!empty)
              page == 1
                  ? {'id': 11, 'name': 'Cotton Kurta', 'image': null, 'avg_rating': 4.3, 'review_count': 3}
                  : {'id': 12, 'name': 'Lunch Box', 'image': null, 'avg_rating': 1, 'review_count': 1},
          ],
          'pagination': {'current_page': page, 'last_page': empty ? 1 : 2, 'per_page': 12, 'total': 2},
        },
      '/vendor/app/reviews/11' => {
          'product': {'id': 11, 'name': 'Cotton Kurta'},
          'reviews': [
            {'id': 3, 'user_name': 'Customer', 'rating': 4, 'comment': '', 'date': '05 Dec 2026'},
            {'id': 2, 'user_name': 'Customer', 'rating': 5, 'comment': 'Fabric is soft', 'date': '01 Dec 2026'},
          ],
          'total_reviews': 27,
          'avg_rating': 4.3,
          'rating_counts': [
            for (final (star, count) in [(5, 14), (4, 10), (3, 0), (2, 2), (1, 1)]) {'star': star, 'count': count},
          ],
        },
      _ => {
          'product': {'id': 12, 'name': 'Lunch Box'},
          'reviews': [
            {'id': 9, 'user_name': 'Customer', 'rating': 1, 'comment': 'Dented', 'date': '02 Dec 2026'},
          ],
          'total_reviews': 1,
          'avg_rating': 1,
          'rating_counts': const [],
        },
    };
    return Response(requestOptions: RequestOptions(), data: {'success': true, 'message': 'ok', 'data': data});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {bool offline = false, bool empty = false}) async {
    tester.view
      ..physicalSize = const Size(400, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi()
      ..offline = offline
      ..empty = empty;
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerReviews(sl);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const ReviewsPage()));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('lists the products and opens one product\'s reviews', (tester) async {
    await open(tester);
    for (final t in ['Cotton Kurta', '4.3', '3 reviews']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tapText(tester, 'View Reviews');
    for (final t in ['All Reviews (27)', '27 total', '14', '10', 'Fabric is soft', 'No comment provided', '05 Dec 2026']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Customer'), findsNWidgets(2));

    // Opening another product closes this one; tapping an open one closes it.
    await tapText(tester, 'Load more');
    await tapText(tester, 'View Reviews');
    expect(find.text('Dented'), findsOneWidget);
    expect(find.text('Fabric is soft'), findsNothing);
    await tapText(tester, 'Lunch Box');
    expect(find.text('Dented'), findsNothing);
  });

  testWidgets('errors offer a retry, for the list and for one product', (tester) async {
    await open(tester, offline: true);
    api.offline = false;
    await tapText(tester, 'Try again');
    api.offline = true;
    await tapText(tester, 'View Reviews');
    expect(find.text('Cotton Kurta'), findsOneWidget);
    api.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('Fabric is soft'), findsOneWidget);
  });

  testWidgets('says so when nothing is reviewed yet', (tester) async {
    await open(tester, empty: true);
    expect(find.textContaining('No products with reviews'), findsOneWidget);
  });
}
