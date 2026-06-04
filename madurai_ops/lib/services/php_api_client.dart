import 'package:dio/dio.dart';

import '../core/config/app_config.dart';

class PhpApiClient {
  PhpApiClient({Dio? client, String baseUrl = AppConfig.phpApiBaseUrl})
      : _client = client ?? Dio(BaseOptions(baseUrl: baseUrl));

  final Dio _client;

  Future<Map<String, dynamic>> health() => _get('/health.php');

  Future<Map<String, dynamic>> demoProfiles() => _get('/demo_profiles.php');

  Future<Map<String, dynamic>> dashboard() => _get('/dashboard.php');

  Future<Map<String, dynamic>> workers({String zone = 'Madurai'}) {
    return _get('/workers.php', queryParameters: <String, Object?>{'zone': zone});
  }

  Future<Map<String, dynamic>> assignTask({
    required String complaintId,
    required String workerId,
    String priority = 'medium',
  }) {
    return _post('/tasks.php', <String, Object?>{
      'complaint_id': complaintId,
      'worker_id': workerId,
      'priority': priority,
    });
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, Object?> queryParameters = const <String, Object?>{},
  }) async {
    final response = await _client.get<Object?>(path, queryParameters: queryParameters);
    return _toMap(response.data);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, Object?> data) async {
    final response = await _client.post<Object?>(path, data: data);
    return _toMap(response.data);
  }

  Map<String, dynamic> _toMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return <String, dynamic>{'value': value};
  }
}
