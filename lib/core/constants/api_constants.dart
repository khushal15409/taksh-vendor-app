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

  // Vendor product management (owned products only).
  static const String products = '/vendor/app/products';
  static const String productOptions = '/vendor/app/products/options';
  static const String productBrands = '/vendor/app/products/brands';
  static String product(Object id) => '/vendor/app/products/$id';
  static String productToggle(Object id) =>
      '/vendor/app/products/$id/toggle-status';
  static String productImage(Object id, Object imageId) =>
      '/vendor/app/products/$id/images/$imageId';

  /// Uploads (photos of papers) can be slow on a mobile connection.
  static const Duration uploadTimeout = Duration(minutes: 3);
}
