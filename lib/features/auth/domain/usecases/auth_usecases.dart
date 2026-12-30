import '../../../../core/utils/typedef.dart';
import '../entities/vendor_session.dart';
import '../repositories/auth_repository.dart';

class SendOtpToMobileUseCase {
  const SendOtpToMobileUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<String> call(String mobile, {bool isSalesman = false}) =>
      _repository.sendOtpToMobile(mobile, isSalesman: isSalesman);
}

class SendOtpToEmailUseCase {
  const SendOtpToEmailUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<String> call(String email, {bool isSalesman = false}) =>
      _repository.sendOtpToEmail(email, isSalesman: isSalesman);
}

class VerifyOtpUseCase {
  const VerifyOtpUseCase(this._repository);
  final AuthRepository _repository;

  ResultFuture<VendorSession> call({
    required String contact,
    required bool isEmail,
    required String otp,
    bool isSalesman = false,
  }) =>
      _repository.verifyOtp(contact: contact, isEmail: isEmail, otp: otp, isSalesman: isSalesman);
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
