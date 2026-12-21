import '../../domain/entities/registration.dart';

Map<String, String> _stringMap(dynamic raw) {
  if (raw is! Map) return const {};
  final out = <String, String>{};
  raw.forEach((k, v) {
    if (v != null && '$v'.isNotEmpty) out['$k'] = '$v';
  });
  return out;
}

class BusinessCheckModel extends BusinessCheck {
  const BusinessCheckModel({required super.mode, required super.token, required super.fill, required super.summary});

  /// `data` of the gst-plan answers: {mode, token, fill, summary}.
  factory BusinessCheckModel.fromApi(Map<String, dynamic> data) => BusinessCheckModel(
        mode: '${data['mode'] ?? ''}',
        token: '${data['token'] ?? ''}',
        fill: _stringMap(data['fill']),
        summary: _stringMap(data['summary']),
      );
}

class VerificationResultModel extends VerificationResult {
  const VerificationResultModel({required super.verified, required super.message, super.match, super.unconfigured});

  /// The verify endpoints answer {status: verified|failed|unconfigured|..., message, match, ...}.
  factory VerificationResultModel.fromApi(Map<String, dynamic> json) {
    final status = '${json['status'] ?? ''}';
    final match = json['match'];
    return VerificationResultModel(
      verified: status == 'verified',
      message: '${json['message'] ?? (status == 'verified' ? 'Verified.' : 'Could not verify that.')}',
      match: match is num ? match.round() : int.tryParse('${match ?? ''}'),
      unconfigured: status == 'unconfigured',
    );
  }
}
