import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injector.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/register_page.dart';
import 'features/intro/presentation/pages/intro_page.dart';
import 'features/dashboard/presentation/pages/dashboard_page.dart';
import 'features/dashboard/presentation/pages/kpi_dashboard_page.dart';
import 'features/documentation/presentation/pages/documentation_page.dart';
import 'features/products/presentation/pages/products_page.dart';
import 'features/products/presentation/pages/product_form_page.dart';
import 'features/products/presentation/pages/product_detail_page.dart';
import 'features/attributes/presentation/pages/attributes_page.dart';
import 'features/attributes/presentation/pages/attribute_form_page.dart';
import 'features/inventory/presentation/pages/inventory_page.dart';
import 'features/inventory/presentation/pages/supplies_page.dart';
import 'features/orders/presentation/pages/orders_page.dart';
import 'features/orders/presentation/pages/order_detail_page.dart';
import 'features/returns/presentation/pages/returns_page.dart';
import 'features/returns/presentation/pages/return_detail_page.dart';
import 'features/reviews/presentation/pages/reviews_page.dart';
import 'features/wallet/presentation/pages/wallet_page.dart';
import 'features/settings/presentation/pages/bank_details_page.dart';
import 'features/settings/presentation/pages/settings_page.dart';
import 'features/support/presentation/pages/support_page.dart';
import 'features/support/presentation/pages/ticket_create_page.dart';
import 'features/support/presentation/pages/ticket_detail_page.dart';
import 'features/notifications/presentation/pages/notifications_page.dart';
import 'features/sub_users/presentation/pages/sub_users_page.dart';
import 'features/sub_users/presentation/pages/sub_user_form_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  final router = GoRouter(
    initialLocation: Uri.base.queryParameters['screen'] ?? '/dashboard',
    routes: [
      GoRoute(path: '/intro', builder: (_, __) => const IntroPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(path: '/dashboard', builder: (_, __) => const DashboardPage()),
      GoRoute(path: '/kpi', builder: (_, __) => const KpiDashboardPage()),
      GoRoute(path: '/products', builder: (_, __) => const ProductsPage()),
      GoRoute(path: '/products/add', builder: (_, __) => const ProductFormPage()),
      GoRoute(path: '/products/:id', builder: (_, s) => ProductDetailPage(productId: s.pathParameters['id']!)),
      GoRoute(path: '/attributes', builder: (_, __) => const AttributesPage()),
      GoRoute(path: '/attributes/add', builder: (_, __) => const AttributeFormPage()),
      GoRoute(path: '/inventory', builder: (_, __) => const InventoryPage()),
      GoRoute(path: '/supplies', builder: (_, __) => const SuppliesPage()),
      GoRoute(path: '/orders', builder: (_, __) => const OrdersPage()),
      GoRoute(path: '/orders/:id', builder: (_, s) => OrderDetailPage(orderId: s.pathParameters['id']!)),
      GoRoute(path: '/returns', builder: (_, __) => const ReturnsPage()),
      GoRoute(path: '/returns/:id', builder: (_, s) => ReturnDetailPage(returnId: s.pathParameters['id']!)),
      GoRoute(path: '/reviews', builder: (_, __) => const ReviewsPage()),
      GoRoute(path: '/wallet', builder: (_, __) => const WalletPage()),
      GoRoute(path: '/bank', builder: (_, __) => const BankDetailsPage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
      GoRoute(path: '/support', builder: (_, __) => const SupportPage()),
      GoRoute(path: '/support/new', builder: (_, __) => const TicketCreatePage()),
      GoRoute(path: '/support/:id', builder: (_, s) => TicketDetailPage(ticketId: s.pathParameters['id']!)),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsPage()),
      GoRoute(path: '/sub-users', builder: (_, __) => const SubUsersPage()),
      GoRoute(path: '/sub-users/add', builder: (_, __) => const SubUserFormPage()),
      GoRoute(path: '/documentation', builder: (_, __) => const DocumentationPage()),
    ],
  );
  runApp(BlocProvider<AuthBloc>.value(
    value: sl<AuthBloc>(),
    child: MaterialApp.router(debugShowCheckedModeBanner: false, theme: AppTheme.light, routerConfig: router),
  ));
}
