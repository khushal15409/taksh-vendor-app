import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../di/injector.dart';
import 'router_refresh.dart';

import '../../features/attributes/presentation/pages/attribute_form_page.dart';
import '../../features/attributes/presentation/pages/attributes_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/intro/data/intro_store.dart';
import '../../features/intro/presentation/pages/intro_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/pages/kpi_dashboard_page.dart';
import '../../features/documentation/presentation/pages/documentation_page.dart';
import '../../features/inventory/presentation/pages/inventory_page.dart';
import '../../features/inventory/presentation/pages/supplies_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/orders/presentation/pages/order_detail_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/products/presentation/pages/product_detail_page.dart';
import '../../features/products/presentation/pages/product_form_page.dart';
import '../../features/products/presentation/pages/products_page.dart';
import '../../features/returns/presentation/pages/return_detail_page.dart';
import '../../features/returns/presentation/pages/returns_page.dart';
import '../../features/reviews/presentation/pages/reviews_page.dart';
import '../../features/salesman/presentation/pages/salesman_dashboard_page.dart';
import '../../features/salesman/presentation/pages/provider_form_page.dart';
import '../../features/salesman/presentation/pages/provider_page.dart';
import '../../features/salesman/presentation/pages/providers_page.dart';
import '../../features/salesman/presentation/pages/salesman_vendor_page.dart';
import '../../features/salesman/presentation/pages/salesman_vendors_page.dart';
import '../../features/settings/presentation/pages/bank_details_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/sub_users/presentation/pages/sub_user_form_page.dart';
import '../../features/sub_users/presentation/pages/sub_users_page.dart';
import '../../features/support/presentation/pages/support_page.dart';
import '../../features/support/presentation/pages/ticket_create_page.dart';
import '../../features/support/presentation/pages/ticket_detail_page.dart';
import '../../features/wallet/presentation/pages/wallet_page.dart';
import 'app_routes.dart';

/// go_router configuration with the sign-in guard (like taksh_e_commerce's `_redirect()`):
/// - still checking the saved login -> splash
/// - signed out, first launch -> the intro slides; afterwards only login / register
/// - signed in -> login / register / splash lead to the dashboard
/// - a salesman stays on the salesman pages (and Documentation), a shop login off them
class AppRouter {
  AppRouter._();

  @visibleForTesting
  static String? redirect(AuthState auth, String location) {
    final onSplash = location == AppRoutes.splash;
    final onIntro = location == AppRoutes.intro;
    final onGuest = location == AppRoutes.login || location == AppRoutes.register;

    switch (auth.status) {
      case AuthStatus.unknown:
        return onSplash ? null : AppRoutes.splash;
      case AuthStatus.unauthenticated:
        // First launch after install: the three intro slides, once. They remember they were seen.
        if (!sl<IntroStore>().seen) return onIntro ? null : AppRoutes.intro;
        return (onGuest) ? null : AppRoutes.login;
      case AuthStatus.authenticated:
        final onSalesman = location.startsWith('${AppRoutes.salesman}/');
        if (auth.session?.isSalesman ?? false) {
          return onSalesman || location == AppRoutes.documentation ? null : AppRoutes.salesmanDashboard;
        }
        return (onSplash || onIntro || onGuest || onSalesman) ? AppRoutes.dashboard : null;
    }
  }

  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: GoRouterRefreshStream(sl<AuthBloc>().stream),
    redirect: (context, state) => redirect(sl<AuthBloc>().state, state.matchedLocation),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashPage()),
      GoRoute(path: AppRoutes.intro, builder: (_, __) => const IntroPage()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginPage()),
      GoRoute(path: AppRoutes.register, builder: (_, __) => const RegisterPage()),
      GoRoute(path: AppRoutes.dashboard, builder: (_, __) => const DashboardPage()),
      GoRoute(path: AppRoutes.kpi, builder: (_, __) => const KpiDashboardPage()),
      GoRoute(path: AppRoutes.products, builder: (_, __) => const ProductsPage()),
      GoRoute(path: AppRoutes.productAdd, builder: (_, __) => const ProductFormPage()),
      GoRoute(
        path: AppRoutes.productEdit,
        builder: (_, s) => ProductFormPage(productId: s.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (_, s) => ProductDetailPage(productId: s.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.attributes, builder: (_, __) => const AttributesPage()),
      GoRoute(path: AppRoutes.attributeAdd, builder: (_, __) => const AttributeFormPage()),
      GoRoute(
        path: AppRoutes.attributeEdit,
        builder: (_, s) => AttributeFormPage(attributeId: s.pathParameters['id']),
      ),
      GoRoute(path: AppRoutes.inventory, builder: (_, __) => const InventoryPage()),
      GoRoute(path: AppRoutes.supplies, builder: (_, __) => const SuppliesPage()),
      GoRoute(
        path: AppRoutes.orders,
        builder: (_, s) => OrdersPage(initialStatus: s.uri.queryParameters['status']),
      ),
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (_, s) => OrderDetailPage(orderId: s.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.returns, builder: (_, __) => const ReturnsPage()),
      GoRoute(
        path: AppRoutes.returnDetail,
        builder: (_, s) => ReturnDetailPage(returnId: s.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.reviews, builder: (_, __) => const ReviewsPage()),
      GoRoute(path: AppRoutes.wallet, builder: (_, __) => const WalletPage()),
      GoRoute(path: AppRoutes.bank, builder: (_, __) => const BankDetailsPage()),
      GoRoute(path: AppRoutes.settings, builder: (_, __) => const SettingsPage()),
      GoRoute(path: AppRoutes.support, builder: (_, __) => const SupportPage()),
      GoRoute(
        path: AppRoutes.ticketCreate,
        builder: (_, s) => TicketCreatePage(orderId: s.uri.queryParameters['order']),
      ),
      GoRoute(
        path: AppRoutes.ticketDetail,
        builder: (_, s) => TicketDetailPage(ticketId: s.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.documentation, builder: (_, __) => const DocumentationPage()),
      GoRoute(path: AppRoutes.subUsers, builder: (_, __) => const SubUsersPage()),
      GoRoute(path: AppRoutes.subUserAdd, builder: (_, __) => const SubUserFormPage()),
      GoRoute(
        path: AppRoutes.subUserEdit,
        builder: (_, s) => SubUserFormPage(subUserId: s.pathParameters['id']),
      ),
      GoRoute(path: AppRoutes.notifications, builder: (_, __) => const NotificationsPage()),
      GoRoute(path: AppRoutes.salesmanDashboard, builder: (_, __) => const SalesmanDashboardPage()),
      GoRoute(
        path: AppRoutes.salesmanVendors,
        builder: (_, s) => SalesmanVendorsPage(show: s.uri.queryParameters['show']),
      ),
      GoRoute(path: AppRoutes.salesmanVendorAdd, builder: (_, __) => const RegisterPage(salesman: true)),
      GoRoute(
        path: AppRoutes.salesmanVendor,
        builder: (_, s) => SalesmanVendorPage(vendorId: s.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.salesmanProviders, builder: (_, __) => const ProvidersPage()),
      GoRoute(path: AppRoutes.salesmanProviderAdd, builder: (_, __) => const ProviderFormPage()),
      GoRoute(
        path: AppRoutes.salesmanProvider,
        builder: (_, s) => ProviderPage(providerId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.salesmanProviderEdit,
        builder: (_, s) => ProviderFormPage(providerId: s.pathParameters['id']),
      ),
    ],
  );
}
