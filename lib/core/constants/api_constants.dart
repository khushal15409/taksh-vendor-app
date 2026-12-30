/// The taksh-admin API (same backend as taksh_e_commerce). Paths are relative to [baseUrl].
class ApiConstants {
  ApiConstants._();

  /// The production admin API. Every call in the app goes here.
  static const String baseUrl = 'https://taksh-admin.takshallinone.in/api';

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Vendor login (same rules as the vendor web panel)
  static const String sendOtp = '/vendor/login/send-otp';
  static const String sendOtpEmail = '/vendor/login/send-otp-email';
  static const String verifyOtp = '/vendor/login/verify-otp';
  static const String me = '/vendor/me';
  static const String logout = '/vendor/logout';

  // Salesman login and first page (same rules as the Salesman tab of the vendor web panel)
  static const String salesmanSendOtp = '/salesman/app/login/send-otp';
  static const String salesmanSendOtpEmail = '/salesman/app/login/send-otp-email';
  static const String salesmanVerifyOtp = '/salesman/app/login/verify-otp';
  static const String salesmanMe = '/salesman/app/me';
  static const String salesmanLogout = '/salesman/app/logout';
  static const String salesmanDashboard = '/salesman/app/dashboard';
  static const String salesmanDocumentation = '/salesman/app/documentation';

  // A salesman's shops (same pages as the web panel's salesman vendors)
  static const String salesmanVendors = '/salesman/app/vendors';
  static String salesmanVendorOf(Object id) => '/salesman/app/vendors/$id';
  static const String salesmanVerifyPan = '/salesman/app/vendors/verify/pan';
  static const String salesmanVerifyBank = '/salesman/app/vendors/verify/bank';

  // The service providers a salesman added (same pages as the web panel's salesman service providers)
  static const String salesmanProviders = '/salesman/app/service-providers';
  static const String salesmanProviderOptions = '/salesman/app/service-providers/options';
  static const String salesmanProviderCities = '/salesman/app/service-providers/cities';
  static const String salesmanProviderVerifyBank = '/salesman/app/service-providers/verify/bank';
  static String salesmanProviderOf(Object id) => '/salesman/app/service-providers/$id';
  static String salesmanProviderStatus(Object id) => '/salesman/app/service-providers/$id/status';
  static String salesmanProviderFileLink(Object id) => '/salesman/app/service-providers/$id/file-link';

  // Vendor registration (same steps as the vendor web panel's "Register as Vendor")
  static const String regStates = '/vendor/registration/states';
  static const String regGst = '/vendor/registration/gst-plan/gst';
  static const String regNonGst = '/vendor/registration/gst-plan/non-gst';
  static const String regVerifyPan = '/vendor/registration/verify/pan';
  static const String regVerifyBank = '/vendor/registration/verify/bank';
  static const String regSubmit = '/vendor/registration/register';

  // Order management (same actions as the vendor web panel's dashboard and order pages)
  static const String orders = '/vendor/orders';
  static const String orderCounts = '/vendor/orders/counts';
  static String orderOf(Object id) => '/vendor/orders/$id';
  static String orderAccept(Object id) => '/vendor/orders/$id/accept';
  static String orderReject(Object id) => '/vendor/orders/$id/reject';
  static String orderImages(Object id) => '/vendor/orders/$id/images';
  static String orderQr(Object id) => '/vendor/orders/$id/qr';
  static String orderReady(Object id) => '/vendor/orders/$id/ready-to-ship';
  static String orderLabelLink(Object id) => '/vendor/orders/$id/label-link';

  // KPI Dashboard (same figures as the vendor web panel's KPI Dashboard)
  static const String kpiDashboard = '/vendor/kpi-dashboard';

  // Vendor product management (owned products only).
  static const String products = '/vendor/app/products';
  static const String productOptions = '/vendor/app/products/options';
  static const String productBrands = '/vendor/app/products/brands';
  static String product(Object id) => '/vendor/app/products/$id';
  static String productToggle(Object id) =>
      '/vendor/app/products/$id/toggle-status';
  static String productImage(Object id, Object imageId) =>
      '/vendor/app/products/$id/images/$imageId';

  // Stock of every variant (same page as the vendor web panel's Inventory)
  static const String inventory = '/vendor/app/inventory';

  // Supplies asked from admin (same page as the vendor web panel's Supplies)
  static const String supplies = '/vendor/app/supplies';
  static const String supplyStock = '/vendor/app/supplies/stock';
  static String supplyReceived(Object id) => '/vendor/app/supplies/$id/received';
  static String supplyMessages(Object id) => '/vendor/app/supplies/$id/messages';

  // Return orders (same pages as the vendor web panel's Return Orders)
  static const String returns = '/vendor/app/returns';
  static String returnOf(Object id) => '/vendor/app/returns/$id';

  // What customers wrote (same page as the vendor web panel's Product Reviews)
  static const String reviews = '/vendor/app/reviews';
  static String reviewsOf(Object productId) => '/vendor/app/reviews/$productId';

  // Wallet (same page as the vendor web panel's Wallet)
  static const String wallet = '/vendor/app/wallet';
  static const String walletRequests = '/vendor/app/wallet/requests';
  static const String walletReceiptLink = '/vendor/app/wallet/receipt-link';
  static const String walletTaxLink = '/vendor/app/wallet/tax-link';

  // Supplier, GST and PAN details (same page as the vendor web panel's Settings)
  static const String settings = '/vendor/app/settings';
  static const String settingsGstCheck = '/vendor/app/settings/gst-check/gst';
  static const String settingsNonGstCheck = '/vendor/app/settings/gst-check/non-gst';
  static const String settingsGst = '/vendor/app/settings/gst';
  static const String settingsPan = '/vendor/app/settings/pan';
  static const String settingsPanVerify = '/vendor/app/settings/pan/verify';

  // Support tickets (same pages as the vendor web panel's Support)
  static const String support = '/vendor/app/support';
  static const String supportOptions = '/vendor/app/support/options';
  static String supportOf(Object id) => '/vendor/app/support/$id';
  static String supportReply(Object id) => '/vendor/app/support/$id/reply';
  static String supportClose(Object id) => '/vendor/app/support/$id/close';

  // "How this panel works" (a salesman asks at salesmanDocumentation)
  static const String documentation = '/vendor/app/documentation';

  // Notifications (same page and bell count as the vendor web panel)
  static const String notifications = '/vendor/app/notifications';
  static const String notificationsUnread = '/vendor/app/notifications/unread-count';
  static const String notificationsReadAll = '/vendor/app/notifications/read-all';
  static String notificationRead(Object id) => '/vendor/app/notifications/$id/read';

  // Staff logins (same pages as the vendor web panel's Sub Users; owner only)
  static const String subUsers = '/vendor/app/sub-users';
  static const String subUserOptions = '/vendor/app/sub-users/options';
  static String subUserOf(Object id) => '/vendor/app/sub-users/$id';
  static String subUserToggle(Object id) => '/vendor/app/sub-users/$id/toggle';

  // Bank account (same page as the vendor web panel's Bank Details)
  static const String bank = '/vendor/app/bank';
  static const String bankVerify = '/vendor/app/bank/verify';

  // Product attributes (same pages as the vendor web panel's Attributes)
  static const String attributes = '/vendor/app/attributes';
  static const String attributeOptions = '/vendor/app/attributes/options';
  static String attribute(Object id) => '/vendor/app/attributes/$id';

  /// Uploads (photos of papers) can be slow on a mobile connection.
  static const Duration uploadTimeout = Duration(minutes: 3);
}
