import 'package:equatable/equatable.dart';

/// Who is signed in: the person, and the shop they work for (a salesman has no shop of their own).
class VendorSession extends Equatable {
  const VendorSession({
    required this.userId,
    required this.mobile,
    required this.name,
    required this.email,
    required this.vendorId,
    required this.shopName,
    required this.vendorName,
    required this.isSubUser,
    this.permissions,
    this.isSalesman = false,
  });

  final int userId;
  final String mobile;
  final String name;
  final String email;
  final int vendorId;
  final String shopName;
  final String vendorName;

  /// A staff login of the shop (works as the owner, limited to [permissions]).
  final bool isSubUser;

  /// Sections a staff login may open; null for the owner (everything).
  final List<String>? permissions;

  /// Signed in on the Salesman tab: opens the salesman's own pages, not the shop's.
  final bool isSalesman;

  String get displayName => name.isNotEmpty ? name : (vendorName.isNotEmpty ? vendorName : shopName);

  bool can(String section) => permissions == null || permissions!.contains(section);

  @override
  List<Object?> get props => [userId, mobile, name, email, vendorId, shopName, vendorName, isSubUser, permissions, isSalesman];
}
