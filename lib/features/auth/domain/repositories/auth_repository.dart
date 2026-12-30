import '../../../../core/utils/typedef.dart';
import '../entities/vendor_session.dart';

abstract class AuthRepository {
  // [isSalesman]: the Salesman tab of the login instead of the Vendor tab.

  /// Texts the code to a 10 digit mobile number. Returns the server's message.
  ResultFuture<String> sendOtpToMobile(String mobile, {bool isSalesman = false});

  /// Emails the code to an address that belongs to an account.
  ResultFuture<String> sendOtpToEmail(String email, {bool isSalesman = false});

  /// Checks the code and signs in. [contact] is the mobile or the email the code went to.
  ResultFuture<VendorSession> verifyOtp({
    required String contact,
    required bool isEmail,
    required String otp,
    bool isSalesman = false,
  });

  /// Opens the app: the saved session, re-checked with the server when online.
  /// Right is null when nobody is signed in.
  ResultFuture<VendorSession?> restoreSession();

  /// Signs out this device (the token is dropped locally even if the server cannot be reached).
  ResultVoid logout();
}
