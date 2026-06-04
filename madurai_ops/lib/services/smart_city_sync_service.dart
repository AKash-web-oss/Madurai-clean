import 'dart:async';

import 'package:dio/dio.dart';

import '../core/config/app_config.dart';

class SmartCitySyncService {
  SmartCitySyncService({
    Dio? phpClient,
    Dio? agentClient,
  })  : _phpClient =
            phpClient ?? Dio(BaseOptions(baseUrl: AppConfig.phpApiBaseUrl)),
        _agentClient =
            agentClient ?? Dio(BaseOptions(baseUrl: AppConfig.agentApiBaseUrl));

  final Dio _phpClient;
  final Dio _agentClient;

  Future<Map<String, dynamic>> fetchSnapshot() async {
    final response = await _phpClient
        .get<Object?>('/sync.php')
        .timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> waitForRealtimeUpdate({
    String cursor = '',
    int timeoutSeconds = 20,
  }) async {
    final response = await _phpClient
        .get<Object?>(
          '/realtime.php',
          queryParameters: <String, Object?>{
            'cursor': cursor,
            'timeout': timeoutSeconds,
          },
          options: Options(
            receiveTimeout: Duration(seconds: timeoutSeconds + 6),
            sendTimeout: const Duration(seconds: 5),
          ),
        )
        .timeout(Duration(seconds: timeoutSeconds + 8));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> runAutomationTick() async {
    if (!AppConfig.agentRuntimeEnabled) {
      return const <String, dynamic>{'success': false, 'disabled': true};
    }
    final response = await _postAgentEndpoint(
      '/api/automation/tick',
      const <String, Object?>{
        'process_pending_complaints': true,
        'process_smart_bins': true,
        'process_waste_listings': true,
        'smart_bin_threshold': 80,
        'limit': 10,
      },
    ).timeout(const Duration(seconds: 45));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> updateTaskStatus({
    required String taskId,
    required String status,
    String? note,
    String? beforeImage,
    String? afterImage,
  }) async {
    final response = await _phpClient.post<Object?>(
      '/tasks.php',
      data: <String, Object?>{
        '_method': 'PATCH',
        'task_id': taskId,
        'status': status,
        if (note != null) 'worker_note': note,
        if (beforeImage != null) 'before_image': beforeImage,
        if (afterImage != null) 'after_image': afterImage,
      },
    ).timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> assignTask({
    required String complaintId,
    required String workerId,
    required String priority,
  }) async {
    final response = await _phpClient.post<Object?>(
      '/tasks.php',
      data: <String, Object?>{
        'complaint_id': complaintId,
        'worker_id': workerId,
        'priority': priority,
      },
    ).timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> updateWorker({
    required String workerId,
    required String availabilityStatus,
    double? lat,
    double? lng,
    String? zone,
  }) async {
    final response = await _phpClient.post<Object?>(
      '/workers.php',
      data: <String, Object?>{
        '_method': 'PATCH',
        'worker_id': workerId,
        'availability_status': availabilityStatus,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (zone != null) 'zone': zone,
      },
    ).timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> updateVendor({
    required String vendorId,
    required bool active,
    String? name,
    String? wasteType,
    String? zone,
    double? rating,
  }) async {
    final response = await _phpClient.post<Object?>(
      '/vendors.php',
      data: <String, Object?>{
        '_method': 'PATCH',
        'id': vendorId,
        'is_active': active,
        if (name != null) 'name': name,
        if (wasteType != null) 'waste_type': wasteType,
        if (zone != null) 'zone': zone,
        if (rating != null) 'rating': rating,
      },
    ).timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> fetchNotifications({
    String role = '',
    String userId = '',
  }) async {
    final response = await _phpClient.get<Object?>(
      '/notifications.php',
      queryParameters: <String, Object?>{
        if (role.isNotEmpty) 'role': role,
        if (userId.isNotEmpty) 'user_id': userId,
      },
    ).timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> markNotificationRead(String id) async {
    final response = await _phpClient.post<Object?>(
      '/notifications.php',
      data: <String, Object?>{
        '_method': 'PATCH',
        'id': id,
      },
    ).timeout(const Duration(seconds: 12));
    return _asMap(response.data);
  }

  Future<Response<Object?>> _postAgentEndpoint(
    String path,
    Map<String, Object?> data,
  ) {
    if (path == '/api/automation/tick') {
      return _phpClient.post<Object?>('/automation_tick.php', data: data);
    }
    if (AppConfig.agentUsePhpProxy) {
      return _phpClient.post<Object?>(
        '/ai_proxy.php',
        data: <String, Object?>{
          'endpoint': path,
          'payload': data,
        },
        options: Options(headers: _agentHeaders()),
      );
    }
    return _agentClient.post<Object?>(
      path,
      data: data,
      options: Options(headers: _agentHeaders()),
    );
  }

  Map<String, String> _agentHeaders() {
    if (AppConfig.maduAiApiKey.isEmpty) {
      return const <String, String>{};
    }
    return <String, String>{'x-madu-ai-key': AppConfig.maduAiApiKey};
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return <String, dynamic>{};
  }
}
