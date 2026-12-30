import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/vendor_session_model.dart';

/// A signed-in answer: the session plus the token to keep.
class LoginResult {
  const LoginResult(this.session, this.token);
  final VendorSessionModel session;
  final String token;
}

abstract class AuthRemoteDataSource {
  Future<String> sendOtpToMobile(String mobile, {bool isSalesman = false});
  Future<String> sendOtpToEmail(String email, {bool isSalesman = false});
  Future<LoginResult> verifyOtp({
    required String contact,
    required bool isEmail,
    required String otp,
    bool isSalesman = false,
  });
  Future<VendorSessionModel> fetchMe({bool isSalesman = false});
  Future<void> logout({bool isSalesman = false});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<String> sendOtpToMobile(String mobile, {bool isSalesman = false}) async {
    final path = isSalesman ? ApiConstants.salesmanSendOtp : ApiConstants.sendOtp;
    final res = await _api.post(path, data: {'mobile': mobile}, public: true);
    return _envelope(res.data)['message'] as String? ?? 'OTP sent to your mobile number.';
  }

  @override
  Future<String> sendOtpToEmail(String email, {bool isSalesman = false}) async {
    final path = isSalesman ? ApiConstants.salesmanSendOtpEmail : ApiConstants.sendOtpEmail;
    final res = await _api.post(path, data: {'email': email}, public: true);
    return _envelope(res.data)['message'] as String? ?? 'We have sent the code to your email.';
  }

  @override
  Future<LoginResult> verifyOtp({
    required String contact,
    required bool isEmail,
    required String otp,
    bool isSalesman = false,
  }) async {
    final res = await _api.post(
      isSalesman ? ApiConstants.salesmanVerifyOtp : ApiConstants.verifyOtp,
      data: {isEmail ? 'email' : 'mobile': contact, 'otp': otp},
      public: true,
    );
    final data = _data(res.data);
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw const ServerException('Login failed. Please try again.');
    }
    return LoginResult(VendorSessionModel.fromApi(data), token);
  }

  @override
  Future<VendorSessionModel> fetchMe({bool isSalesman = false}) async {
    final res = await _api.get(isSalesman ? ApiConstants.salesmanMe : ApiConstants.me);
    return VendorSessionModel.fromApi(_data(res.data));
  }

  @override
  Future<void> logout({bool isSalesman = false}) async {
    await _api.post(isSalesman ? ApiConstants.salesmanLogout : ApiConstants.logout);
  }

  Map<String, dynamic> _envelope(dynamic body) {
    if (body is! Map) throw const ServerException('Unexpected response from the server.');
    final map = body.cast<String, dynamic>();
    if (map['success'] != true) {
      throw ServerException(map['message'] as String? ?? 'Request failed');
    }
    return map;
  }

  Map<String, dynamic> _data(dynamic body) {
    final data = _envelope(body)['data'];
    if (data is! Map) throw const ServerException('Unexpected response from the server.');
    return data.cast<String, dynamic>();
  }
}
