import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/data/models/registration_models.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../domain/entities/bank_details.dart';

/// /api/vendor/app/bank: the same page as the vendor web panel's Bank Details.
class BankRemoteDataSource {
  const BankRemoteDataSource(this._api);
  final ApiClient _api;

  Future<BankDetails> get() async {
    final data = _data((await _api.get(ApiConstants.bank)).data);
    final b = data['bank'];
    if (b is! Map) throw const ServerException('Unexpected response from the server.');
    String text(String key) => '${b[key] ?? ''}';
    return BankDetails(
      account: text('bank_account_number'),
      ifsc: text('ifsc_code'),
      holder: text('bank_holder_name'),
      bank: text('bank_name'),
      branch: text('bank_branch'),
      upi: text('upi'),
      fileUrl: text('file_url').isEmpty ? null : text('file_url'),
      verified: data['verified'] == true,
      locked: data['locked'] == true,
    );
  }

  Future<VerificationResult> verify({required String account, required String ifsc, required String name}) async =>
      VerificationResultModel.fromApi(
        _data((await _api.post(ApiConstants.bankVerify, data: {'account': account, 'ifsc': ifsc, 'name': name})).data),
      );

  /// Returns the server's message.
  Future<String> save(Map<String, String> fields, PickedDoc? file) async {
    final form = FormData.fromMap(fields);
    if (file != null) {
      form.files.add(MapEntry('bank_file', await MultipartFile.fromFile(file.path, filename: file.name)));
    }
    final body = (await _api.post(ApiConstants.bank, data: form, timeout: ApiConstants.uploadTimeout)).data;
    if (body is Map && body['success'] == true) return '${body['message']}';
    throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
  }

  Map<String, dynamic> _data(Object? body) {
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw ServerException(
        body is Map && body['success'] != true
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
    }
    return (body['data'] as Map).cast<String, dynamic>();
  }
}
