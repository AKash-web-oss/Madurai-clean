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

  Future<AgentInvocationResult> executeOpsTask({
    required String taskId,
    required Map<String, Object?> complaintData,
    String wasteType = 'mixed',
    Map<String, Object?> location = const <String, Object?>{},
    String priority = 'medium',
  }) {
    return _postEndpoint('/api/ops/execute-task', <String, Object?>{
      'task_id': taskId,
      'complaint_data': complaintData,
      'waste_type': wasteType,
      'location': location,
      'priority': priority,
    });
  }

  Future<AgentInvocationResult> processQueue({int limit = 8}) {
    return _invoke(<String, Object?>{'mode': 'process_queue', 'limit': limit});
  }

  Future<AgentInvocationResult> runDailyInsights() {
    return _invoke(const <String, Object?>{'mode': 'daily_insights'});
  }

  Future<AgentAssistantResult> askWorkerAssistant({
    required String question,
    String userId = 'worker-101',
    Map<String, Object?> context = const <String, Object?>{},
  }) async {
    final result = await _invoke(<String, Object?>{
      'mode': 'assistant',
      'assistant': 'worker',
      'question': question,
      'user_id': userId,
      'context': context,
    });
    return AgentAssistantResult.fromMap(result.data);
  }

  Future<AgentAssistantResult> askAdminCopilot({
    required String question,
    String userId = 'city-admin',
    Map<String, Object?> context = const <String, Object?>{},
  }) async {
    final result = await _invoke(<String, Object?>{
      'mode': 'assistant',
      'assistant': 'admin',
      'question': question,
      'user_id': userId,
      'context': context,
    });
    return AgentAssistantResult.fromMap(result.data);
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
