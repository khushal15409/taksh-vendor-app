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
  Future<String> sendOtpToMobile(String mobile);
  Future<String> sendOtpToEmail(String email);
  Future<LoginResult> verifyOtp({required String contact, required bool isEmail, required String otp});
  Future<VendorSessionModel> fetchMe();
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<String> sendOtpToMobile(String mobile) async {
    final res = await _api.post(ApiConstants.sendOtp, data: {'mobile': mobile}, public: true);
    return _envelope(res.data)['message'] as String? ?? 'OTP sent to your mobile number.';
  }

  @override
  Future<String> sendOtpToEmail(String email) async {
    final res = await _api.post(ApiConstants.sendOtpEmail, data: {'email': email}, public: true);
    return _envelope(res.data)['message'] as String? ?? 'We have sent the code to your email.';
  }

  @override
  Future<LoginResult> verifyOtp({required String contact, required bool isEmail, required String otp}) async {
    final res = await _api.post(
      ApiConstants.verifyOtp,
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
  Future<VendorSessionModel> fetchMe() async {
    final res = await _api.get(ApiConstants.me);
    return VendorSessionModel.fromApi(_data(res.data));
  }

  @override
  Future<void> logout() async {
    await _api.post(ApiConstants.logout);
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
