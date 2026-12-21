import '../../../../core/utils/typedef.dart';
import '../entities/registration.dart';

abstract class RegistrationRepository {
  ResultFuture<List<String>> getStates();

  /// Step 1, "Yes, I have GST".
  ResultFuture<BusinessCheck> checkGst(String gstin);

  /// Step 1, "No GST": PAN, name, email, address and EID ([form] uses the server's field names).
  ResultFuture<BusinessCheck> checkNonGst(Map<String, String> form);

  ResultFuture<VerificationResult> verifyPan(String pan);
  ResultFuture<VerificationResult> verifyBank({required String account, required String ifsc, required String name});

  /// Sends the registration. Right is the server's message (waiting for admin approval).
  ResultFuture<String> submit(RegistrationSubmission submission);
}
