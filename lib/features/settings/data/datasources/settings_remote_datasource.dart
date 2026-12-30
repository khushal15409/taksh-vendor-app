import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/data/models/registration_models.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../domain/entities/business_profile.dart';

/// /api/vendor/app/settings: the same page as the vendor web panel's Settings.
class SettingsRemoteDataSource {
  const SettingsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<BusinessProfile> get() async {
    final data = _data((await _api.get(ApiConstants.settings)).data);
    final supplier = data['supplier'], gst = data['gst'], pan = data['pan'];
    if (supplier is! Map || gst is! Map || pan is! Map) {
      throw const ServerException('Unexpected response from the server.');
    }
    String text(Map from, String key) => '${from[key] ?? ''}';
    final plan = gst['plan'];
    return BusinessProfile(
      supplier: SupplierDetails(
        legalName: text(supplier, 'vendor_name'),
        ownerName: text(supplier, 'owner_name'),
        shopName: text(supplier, 'shop_name'),
        email: text(supplier, 'email'),
        mobile: text(supplier, 'mobile_number'),
        pincode: text(supplier, 'pincode'),
        address: text(supplier, 'address'),
        shopAddress: text(supplier, 'shop_address'),
      ),
      plan: plan is Map ? BusinessCheckModel.fromApi(plan.cast<String, dynamic>()) : null,
      gstNumber: text(gst, 'gst_number'),
      gstFile: _paper(gst['gst_file']),
      eidFile: _paper(gst['non_gst_file']),
      panNumber: text(pan, 'pan_number'),
      panVerified: pan['verified'] == true,
      panLocked: pan['locked'] == true,
      panFile: _paper(pan['pan_file']),
    );
  }

  Future<BusinessCheck> checkGst(String gstin) async =>
      BusinessCheckModel.fromApi(_data((await _api.post(ApiConstants.settingsGstCheck, data: {'gstin': gstin})).data));

  Future<BusinessCheck> checkNonGst(Map<String, String> form) async =>
      BusinessCheckModel.fromApi(_data((await _api.post(ApiConstants.settingsNonGstCheck, data: form)).data));

  Future<VerificationResult> verifyPan(String pan) async =>
      VerificationResultModel.fromApi(_data((await _api.post(ApiConstants.settingsPanVerify, data: {'pan': pan})).data));

  /// Both return the server's message.
  Future<String> saveGst(Map<String, String> fields, Map<String, PickedDoc> files) =>
      _save(ApiConstants.settingsGst, fields, files);

  Future<String> savePan(Map<String, String> fields, Map<String, PickedDoc> files) =>
      _save(ApiConstants.settingsPan, fields, files);

  Future<String> _save(String path, Map<String, String> fields, Map<String, PickedDoc> files) async {
    final form = FormData.fromMap(fields);
    for (final f in files.entries) {
      form.files.add(MapEntry(f.key, await MultipartFile.fromFile(f.value.path, filename: f.value.name)));
    }
    final body = (await _api.post(path, data: form, timeout: ApiConstants.uploadTimeout)).data;
    if (body is Map && body['success'] == true) return '${body['message']}';
    throw _refused(body);
  }

  PaperOnFile? _paper(Object? json) {
    final url = json is Map ? '${json['url'] ?? ''}' : '';
    return url.isEmpty ? null : PaperOnFile(url: url, verified: (json! as Map)['verified'] == true);
  }

  Map<String, dynamic> _data(Object? body) {
    if (body is! Map || body['success'] != true || body['data'] is! Map) throw _refused(body);
    return (body['data'] as Map).cast<String, dynamic>();
  }

  ServerException _refused(Object? body) => ServerException(
        body is Map && body['success'] != true
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
}
