import '../../../../core/utils/typedef.dart';
import '../entities/vendor_session.dart';

abstract class AuthRepository {
  /// Texts the code to a 10 digit mobile number. Returns the server's message.
  ResultFuture<String> sendOtpToMobile(String mobile);

  /// Emails the code to an address that belongs to a vendor account.
  ResultFuture<String> sendOtpToEmail(String email);

  /// Checks the code and signs in. [contact] is the mobile or the email the code went to.
  ResultFuture<VendorSession> verifyOtp({required String contact, required bool isEmail, required String otp});

  /// Opens the app: the saved session, re-checked with the server when online.
  /// Right is null when nobody is signed in.
  ResultFuture<VendorSession?> restoreSession();

  /// Signs out this device (the token is dropped locally even if the server cannot be reached).
  ResultVoid logout();
}
