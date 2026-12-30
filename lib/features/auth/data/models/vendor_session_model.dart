import '../../domain/entities/vendor_session.dart';

/// JSON <-> [VendorSession]. Reads both the verify-otp and the /me answers
/// (`data.user`, `data.vendor`, `data.is_sub_user`, `data.permissions`); a salesman's have only `data.user`.
class VendorSessionModel extends VendorSession {
  const VendorSessionModel({
    required super.userId,
    required super.mobile,
    required super.name,
    required super.email,
    required super.vendorId,
    required super.shopName,
    required super.vendorName,
    required super.isSubUser,
    super.permissions,
    super.isSalesman,
  });

  factory VendorSessionModel.fromApi(Map<String, dynamic> data) {
    final user = (data['user'] as Map?)?.cast<String, dynamic>() ?? const {};
    final vendor = (data['vendor'] as Map?)?.cast<String, dynamic>() ?? const {};
    final perms = data['permissions'];

    return VendorSessionModel(
      userId: _int(user['id']),
      mobile: '${user['mobile'] ?? ''}',
      name: '${user['name'] ?? ''}',
      email: '${user['email'] ?? ''}',
      vendorId: _int(vendor['id']),
      shopName: '${vendor['shop_name'] ?? ''}',
      vendorName: '${vendor['vendor_name'] ?? ''}',
      isSubUser: data['is_sub_user'] == true,
      permissions: perms is List ? perms.map((e) => '$e').toList() : null,
      isSalesman: user['user_type'] == 'salesman',
    );
  }

  factory VendorSessionModel.fromJson(Map<String, dynamic> j) => VendorSessionModel(
        userId: _int(j['userId']),
        mobile: '${j['mobile'] ?? ''}',
        name: '${j['name'] ?? ''}',
        email: '${j['email'] ?? ''}',
        vendorId: _int(j['vendorId']),
        shopName: '${j['shopName'] ?? ''}',
        vendorName: '${j['vendorName'] ?? ''}',
        isSubUser: j['isSubUser'] == true,
        permissions: j['permissions'] is List ? (j['permissions'] as List).map((e) => '$e').toList() : null,
        isSalesman: j['isSalesman'] == true, // absent in a session saved by an older version: a vendor
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'mobile': mobile,
        'name': name,
        'email': email,
        'vendorId': vendorId,
        'shopName': shopName,
        'vendorName': vendorName,
        'isSubUser': isSubUser,
        'permissions': permissions,
        'isSalesman': isSalesman,
      };

  static int _int(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}') ?? 0;
}
