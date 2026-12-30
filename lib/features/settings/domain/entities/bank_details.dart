/// The account the earnings are paid into.
class BankDetails {
  const BankDetails({
    required this.account,
    required this.ifsc,
    required this.holder,
    required this.bank,
    required this.branch,
    required this.upi,
    required this.verified,
    required this.locked,
    this.fileUrl,
  });

  final String account;
  final String ifsc;
  final String holder;
  final String bank;
  final String branch;
  final String upi;
  final bool verified;

  /// An account is on file, so it can only be read; Taksh changes it.
  final bool locked;

  /// The passbook or cheque on file.
  final String? fileUrl;
}
