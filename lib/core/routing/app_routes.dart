/// Route paths. Mirrors the route names of the vendor web panel.
class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const intro = '/intro';
  static const login = '/login';
  static const register = '/register';

  static const dashboard = '/dashboard';
  static const kpi = '/kpi';

  static const products = '/products';
  static const productAdd = '/products/add';
  static const productEdit = '/products/:id/edit';
  static const productDetail = '/products/:id';

  static const attributes = '/attributes';
  static const attributeAdd = '/attributes/add';
  static const attributeEdit = '/attributes/:id/edit';

  static const inventory = '/inventory';
  static const supplies = '/supplies';

  static const orders = '/orders';
  static const orderDetail = '/orders/:id';
  static const returns = '/returns';
  static const returnDetail = '/returns/:id';
  static const reviews = '/reviews';

  static const wallet = '/wallet';
  static const bank = '/bank';
  static const settings = '/settings';

  static const support = '/support';
  static const ticketCreate = '/support/new';
  static const ticketDetail = '/support/:id';
  static const documentation = '/documentation';

  static const subUsers = '/sub-users';
  static const subUserAdd = '/sub-users/add';
  static const subUserEdit = '/sub-users/:id/edit';

  static const notifications = '/notifications';

  static String ordersOf(String status) => '/orders?status=$status';
  static String productDetailOf(Object id) => '/products/$id';
  static String productEditOf(Object id) => '/products/$id/edit';
  static String attributeEditOf(Object id) => '/attributes/$id/edit';
  static String orderDetailOf(Object id) => '/orders/$id';
  static String returnDetailOf(Object id) => '/returns/$id';
  /// Asking for help about one order.
  static String ticketCreateFor(Object orderId) => '/support/new?order=$orderId';
  static String ticketDetailOf(Object id) => '/support/$id';
  static String subUserEditOf(Object id) => '/sub-users/$id/edit';
}
