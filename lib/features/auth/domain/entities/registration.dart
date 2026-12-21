import 'package:equatable/equatable.dart';

/// A passed step 1 check. [token] is posted back with the form; [fill] holds the values the
/// check locked (field name -> value); [summary] is what the confirmation card shows.
class BusinessCheck extends Equatable {
  const BusinessCheck({required this.mode, required this.token, required this.fill, required this.summary});

  /// 'gst' (GSTIN checked) or 'non_gst' (PAN + EID checked).
  final String mode;
  final String token;
  final Map<String, String> fill;
  final Map<String, String> summary;

  bool get isGst => mode == 'gst';
  bool get panVerified => fill['pan_verified'] == '1';

  @override
  List<Object?> get props => [mode, token, fill, summary];
}

/// The answer of a PAN or bank check.
class VerificationResult extends Equatable {
  const VerificationResult({required this.verified, required this.message, this.match, this.unconfigured = false});

  final bool verified;
  final String message;

  /// How well the name matched, 0-100 (null when not given).
  final int? match;

  /// The check service is not set up on the server; the form can still be sent.
  final bool unconfigured;

  @override
  List<Object?> get props => [verified, message, match, unconfigured];
}

/// A file picked on the phone.
class PickedDoc extends Equatable {
  const PickedDoc({required this.path, required this.name, required this.sizeBytes});

  final String path;
  final String name;
  final int sizeBytes;

  @override
  List<Object?> get props => [path, name, sizeBytes];
}

/// Everything the registration form sends: text fields and files (by field name).
class RegistrationSubmission extends Equatable {
  const RegistrationSubmission({required this.fields, required this.files});

  final Map<String, String> fields;

  /// field name -> files ('shop_images' may hold several, the rest one).
  final Map<String, List<PickedDoc>> files;

  @override
  List<Object?> get props => [fields, files];
}
