import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/kpi_dashboard.dart';
import '../kpi_mapper.dart';

class KpiRemoteDataSource {
  const KpiRemoteDataSource(this._api);
  final ApiClient _api;

  Future<KpiDashboard> fetch() async {
    final res = await _api.get(ApiConstants.kpiDashboard);
    final body = res.data;
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw ServerException(
        body is Map && body['success'] != true
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
    }
    return kpiDashboardFromApi(Map<String, dynamic>.from(body['data'] as Map));
  }
}
