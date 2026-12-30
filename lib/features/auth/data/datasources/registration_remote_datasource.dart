import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/registration.dart';
import '../models/registration_models.dart';

abstract class RegistrationRemoteDataSource {
  Future<List<String>> getStates();
  Future<BusinessCheckModel> checkGst(String gstin);
  Future<BusinessCheckModel> checkNonGst(Map<String, String> form);
  Future<VerificationResultModel> verifyPan(String pan);
  Future<VerificationResultModel> verifyBank({required String account, required String ifsc, required String name});
  Future<String> submit(RegistrationSubmission submission);
}

class RegistrationRemoteDataSourceImpl implements RegistrationRemoteDataSource {
  const RegistrationRemoteDataSourceImpl(this._api, {this.salesman = false});
  final ApiClient _api;

  /// A signed-in salesman adding a shop: his own endpoints for the checks and the save (approved at once).
  /// Otherwise a vendor signing up, with nobody signed in.
  final bool salesman;

  @override
  Future<List<String>> getStates() async {
    final res = await _api.get(ApiConstants.regStates, public: true);
    final list = _data(res.data)['states'];
    return list is List ? list.map((e) => '$e').toList() : <String>[];
  }

  @override
  Future<BusinessCheckModel> checkGst(String gstin) async {
    final res = await _api.post(ApiConstants.regGst, data: {'gstin': gstin}, public: true);
    return BusinessCheckModel.fromApi(_data(res.data));
  }

  @override
  Future<BusinessCheckModel> checkNonGst(Map<String, String> form) async {
    final res = await _api.post(ApiConstants.regNonGst, data: form, public: true);
    return BusinessCheckModel.fromApi(_data(res.data));
  }

  @override
  Future<VerificationResultModel> verifyPan(String pan) async {
    final res = await _api.post(
      salesman ? ApiConstants.salesmanVerifyPan : ApiConstants.regVerifyPan,
      data: {'pan': pan},
      public: !salesman,
    );
    return VerificationResultModel.fromApi(_plain(res.data));
  }

  @override
  Future<VerificationResultModel> verifyBank({required String account, required String ifsc, required String name}) async {
    final res = await _api.post(
      salesman ? ApiConstants.salesmanVerifyBank : ApiConstants.regVerifyBank,
      data: {'account': account, 'ifsc': ifsc, 'name': name},
      public: !salesman,
    );
    return VerificationResultModel.fromApi(_plain(res.data));
  }

  @override
  Future<String> submit(RegistrationSubmission submission) async {
    final form = FormData.fromMap(submission.fields);

    for (final entry in submission.files.entries) {
      for (final doc in entry.value) {
        // shop_images is a list on the server; every other document is a single file.
        final key = entry.key == 'shop_images' ? 'shop_images[]' : entry.key;
        form.files.add(MapEntry(key, await MultipartFile.fromFile(doc.path, filename: doc.name)));
      }
    }

    final res = await _api.post(
      salesman ? ApiConstants.salesmanVendors : ApiConstants.regSubmit,
      data: form,
      public: !salesman,
      timeout: ApiConstants.uploadTimeout,
    );
    final body = res.data;
    if (body is Map && body['success'] == true) {
      return '${body['message'] ?? 'Vendor registration successful. Waiting for admin approval.'}';
    }
    throw ServerException(body is Map ? '${body['message'] ?? 'Registration failed.'}' : 'Registration failed.');
  }

  /// The API envelope's `data`.
  Map<String, dynamic> _data(dynamic body) {
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
    }
    return (body['data'] as Map).cast<String, dynamic>();
  }

  /// The verify endpoints answer without the envelope.
  Map<String, dynamic> _plain(dynamic body) {
    if (body is! Map) throw const ServerException('Unexpected response from the server.');
    return body.cast<String, dynamic>();
  }
}
