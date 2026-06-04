import 'package:dio/dio.dart';

import '../core/config/app_config.dart';
import 'agent_api_client.dart';
import 'agent_models.dart';

class AgentCoordinator {
  AgentCoordinator({
    AgentApiClient? apiClient,
    Dio? client,
    Dio? proxyClient,
    String baseUrl = AppConfig.agentApiBaseUrl,
    Duration requestTimeout = const Duration(seconds: 30),
  }) : _apiClient = apiClient ??
            AgentApiClient(
              agentClient: client,
              phpClient: proxyClient,
              agentBaseUrl: baseUrl,
              timeout: requestTimeout,
            );

  final AgentApiClient _apiClient;

  Future<AgentInvocationResult> ingestEvent(AgentEvent event) {
    return _invoke(event.toRequestBody());
  }

  Future<AgentInvocationResult> analyzeComplaint({
    required String complaintText,
    required String userId,
    required Map<String, Object?> location,
    String? complaintId,
    String sourceType = 'complaint',
    String? listingRef,
  }) {
    return _postEndpoint('/api/analyze-complaint', <String, Object?>{
      'complaint_text': complaintText,
      'user_id': userId,
      'location': location,
      if (complaintId != null) 'complaint_id': complaintId,
      'source_type': sourceType,
      if (listingRef != null) 'listing_ref': listingRef,
    });
  }

  Future<AgentInvocationResult> processQueue({int limit = 8}) {
    return _invoke(<String, Object?>{'mode': 'process_queue', 'limit': limit});
  }

  Future<AgentInvocationResult> runDailyInsights() {
    return _invoke(const <String, Object?>{'mode': 'daily_insights'});
  }

  Future<AgentAssistantResult> askCitizenAssistant({
    required String question,
    String userId = 'demo_citizen',
    Map<String, Object?> context = const <String, Object?>{},
  }) async {
    final result = await _invoke(<String, Object?>{
      'mode': 'assistant',
      'assistant': 'citizen',
      'question': question,
      'user_id': userId,
      'context': context,
    });
    return AgentAssistantResult.fromMap(result.data);
  }

  Future<AgentAssistantResult> askGuestCitizenAssistant({
    required String sessionId,
    required String question,
    String? complaintId,
    String phone = '',
    Map<String, Object?> context = const <String, Object?>{},
  }) async {
    final result = await _invoke(<String, Object?>{
      'mode': 'guest_assistant',
      'assistant': 'citizen',
      'question': question,
      'user_id': sessionId,
      'complaint_id': complaintId,
      'payload': <String, Object?>{'phone': phone},
      'context': context,
    });
    return AgentAssistantResult.fromMap(result.data);
  }

  Future<AgentInvocationResult> processGuestComplaint({
    required String complaintId,
    required String phone,
    bool synchronous = true,
  }) {
    return _invoke(<String, Object?>{
      'mode': 'process_guest_complaint',
      'complaint_id': complaintId,
      'synchronous': synchronous,
      'payload': <String, Object?>{'phone': phone},
    });
  }

  Future<AgentInvocationResult> fetchGuestComplaintReports({
    required String complaintId,
    required String phone,
  }) {
    return _invoke(<String, Object?>{
      'mode': 'monitoring',
      'complaint_id': complaintId,
      'payload': <String, Object?>{'phone': phone},
    });
  }

  Future<AgentInvocationResult> health() {
    return _invoke(const <String, Object?>{'mode': 'health'}, retry: false);
  }

  Future<AgentInvocationResult> monitoring() {
    return _invoke(const <String, Object?>{'mode': 'monitoring'});
  }

  Future<AgentInvocationResult> _invoke(
    Map<String, Object?> body, {
    bool retry = true,
  }) {
    return _postEndpoint('/api/agent/execute', body, retry: retry);
  }

  Future<AgentInvocationResult> _postEndpoint(
    String path,
    Map<String, Object?> body, {
    bool retry = true,
  }) {
    return _apiClient.postAgent(path, body, retry: retry);
  }
}
