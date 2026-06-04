import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';

class PhpApiClient {
  PhpApiClient({Dio? client, String baseUrl = AppConfig.phpApiBaseUrl})
      : _client = client ?? Dio(BaseOptions(baseUrl: baseUrl));

  final Dio _client;

  Future<Map<String, dynamic>> health() => _get('/health.php');

  Future<Map<String, dynamic>> demoProfiles() => _get('/demo_profiles.php');

  Future<Map<String, dynamic>> dashboard() => _get('/dashboard.php');

  Future<Map<String, dynamic>> createComplaint({
    required String citizenId,
    required String category,
    required String description,
    required double lat,
    required double lng,
    String severity = 'medium',
    String wasteType = 'mixed',
    String? beforeImage,
  }) {
    return _post('/complaints.php', <String, Object?>{
      'citizen_id': citizenId,
      'category': category,
      'description': description,
      'lat': lat,
      'lng': lng,
      'severity': severity,
      'waste_type': wasteType,
      if (beforeImage != null) 'before_image': beforeImage,
    });
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await _client.get<Object?>(path);
    return _toMap(response.data);
  }

  Future<Map<String, dynamic>> _post(
      String path, Map<String, Object?> data) async {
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
