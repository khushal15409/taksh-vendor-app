import '../../../../core/utils/typedef.dart';
import '../entities/vendor_session.dart';
import '../repositories/auth_repository.dart';

class SendOtpToMobileUseCase {
  const SendOtpToMobileUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<String> call(String mobile) => _repository.sendOtpToMobile(mobile);
}

class SendOtpToEmailUseCase {
  const SendOtpToEmailUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<String> call(String email) => _repository.sendOtpToEmail(email);
}

class VerifyOtpUseCase {
  const VerifyOtpUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<VendorSession> call({required String contact, required bool isEmail, required String otp}) =>
      _repository.verifyOtp(contact: contact, isEmail: isEmail, otp: otp);
}

class RestoreSessionUseCase {
  const RestoreSessionUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<VendorSession?> call() => _repository.restoreSession();
}

class LogoutUseCase {
  const LogoutUseCase(this._repository);
  final AuthRepository _repository;

  ResultVoid call() => _repository.logout();
}
