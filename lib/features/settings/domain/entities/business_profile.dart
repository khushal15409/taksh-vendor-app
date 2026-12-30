import 'package:equatable/equatable.dart';

import '../../../auth/domain/entities/registration.dart';

/// A paper on file, with its review state.
class PaperOnFile {
  const PaperOnFile({required this.url, required this.verified});
  final String url;
  final bool verified;
}

/// Shown only; Taksh changes these.
class SupplierDetails extends Equatable {
  const SupplierDetails({
    required this.legalName,
    required this.ownerName,
    required this.shopName,
    required this.email,
    required this.mobile,
    required this.pincode,
    required this.address,
    required this.shopAddress,
  });

  final String legalName;
  final String ownerName;
  final String shopName;
  final String email;
  final String mobile;
  final String pincode;
  final String address;
  final String shopAddress;

  @override
  List<Object?> get props => [legalName, ownerName, shopName, email, mobile, pincode, address, shopAddress];
}

/// The Settings page: supplier, GST and PAN details.
class BusinessProfile {
  const BusinessProfile({
    required this.supplier,
    required this.gstNumber,
    required this.panNumber,
    required this.panVerified,
    required this.panLocked,
    this.plan,
    this.gstFile,
    this.eidFile,
    this.panFile,
  });

  final SupplierDetails supplier;

  /// The GST / non-GST check already passed (its token is empty), or null.
  final BusinessCheck? plan;
  final String gstNumber;
  final PaperOnFile? gstFile;
  final PaperOnFile? eidFile;

  final String panNumber;
  final bool panVerified;

  /// By the non-GST check.
  final bool panLocked;
  final PaperOnFile? panFile;
}
