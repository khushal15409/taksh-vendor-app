import '../../../../core/utils/typedef.dart';
import '../entities/registration.dart';
import '../repositories/registration_repository.dart';

class GetStatesUseCase {
  const GetStatesUseCase(this._repository);
  final RegistrationRepository _repository;
  ResultFuture<List<String>> call() => _repository.getStates();
}

class CheckGstUseCase {
  const CheckGstUseCase(this._repository);
  final RegistrationRepository _repository;
  ResultFuture<BusinessCheck> call(String gstin) => _repository.checkGst(gstin);
}

class CheckNonGstUseCase {
  const CheckNonGstUseCase(this._repository);
  final RegistrationRepository _repository;
  ResultFuture<BusinessCheck> call(Map<String, String> form) => _repository.checkNonGst(form);
}

class VerifyPanUseCase {
  const VerifyPanUseCase(this._repository);
  final RegistrationRepository _repository;
  ResultFuture<VerificationResult> call(String pan) => _repository.verifyPan(pan);
}

class VerifyBankUseCase {
  const VerifyBankUseCase(this._repository);
  final RegistrationRepository _repository;
  ResultFuture<VerificationResult> call({required String account, required String ifsc, required String name}) =>
      _repository.verifyBank(account: account, ifsc: ifsc, name: name);
}

class SubmitRegistrationUseCase {
  const SubmitRegistrationUseCase(this._repository);
  final RegistrationRepository _repository;
  ResultFuture<String> call(RegistrationSubmission submission) => _repository.submit(submission);
}
