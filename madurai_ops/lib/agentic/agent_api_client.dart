import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/config/app_config.dart';
import 'agent_models.dart';

class AgentApiClient {
  AgentApiClient({
    Dio? agentClient,
    Dio? phpClient,
    String agentBaseUrl = AppConfig.agentApiBaseUrl,
    String phpBaseUrl = AppConfig.phpApiBaseUrl,
    Duration timeout = const Duration(seconds: 30),
    int retryAttempts = 3,
  })  : _agentClient = agentClient ?? Dio(BaseOptions(baseUrl: agentBaseUrl)),
        _phpClient = phpClient ?? Dio(BaseOptions(baseUrl: phpBaseUrl)),
        _timeout = timeout,
        _retryAttempts = retryAttempts.clamp(1, 5).toInt();

  final Dio _agentClient;
  final Dio _phpClient;
  final Duration _timeout;
  final int _retryAttempts;

  Future<AgentInvocationResult> postAgent(
    String path,
    Map<String, Object?> body, {
    bool retry = true,
  }) async {
    Object? lastError;
    final attempts = retry ? _retryAttempts : 1;
    for (var attempt = 0; attempt < attempts; attempt += 1) {
      try {
        final response = await _postAgentRequest(path, body).timeout(_timeout);
        final data = _mapFromUnknown(response.data);
        if (_isNonJsonPayload(data)) {
          throw AgentApiException(
            'Agent response was not valid JSON',
            statusCode: response.statusCode,
          );
        }
        final result = AgentInvocationResult(
          statusCode: response.statusCode ?? 200,
          data: data,
        );
        if (!_shouldRetry(result.statusCode) || attempt == attempts - 1) {
          if (!result.isSuccess) {
            throw AgentApiException(
              result.errorMessage,
              statusCode: result.statusCode,
            );
          }
          return result;
        }
      } catch (error) {
        lastError = error;
        if (attempt == attempts - 1) {
          if (error is AgentApiException) {
            rethrow;
          }
          throw AgentApiException(error.toString());
        }
      }
      await Future<void>.delayed(Duration(milliseconds: 250 * (1 << attempt)));
    }
    throw AgentApiException(lastError?.toString() ?? 'Agent request failed');
  }

  Future<Map<String, dynamic>> getPhp(
    String path, {
    Map<String, Object?> queryParameters = const <String, Object?>{},
  }) async {
    final response = await _phpClient
        .get<Object?>(
          path,
          queryParameters: queryParameters,
          options: Options(headers: _phpHeaders()),
        )
        .timeout(_timeout);
    return _mapFromUnknown(response.data);
  }

  Future<Map<String, dynamic>> postPhp(
    String path,
    Map<String, Object?> data,
  ) async {
    final response = await _phpClient
        .post<Object?>(
          path,
          data: data,
          options: Options(headers: _phpHeaders()),
        )
        .timeout(_timeout);
    return _mapFromUnknown(response.data);
  }

  Future<Map<String, dynamic>> deletePhp(
    String path,
    Map<String, Object?> data,
  ) async {
    final response = await _phpClient
        .delete<Object?>(
          path,
          data: data,
          options: Options(headers: _phpHeaders()),
        )
        .timeout(_timeout);
    return _mapFromUnknown(response.data);
  }

  Future<Response<Object?>> _postAgentRequest(
    String path,
    Map<String, Object?> body,
  ) {
    if (AppConfig.agentUsePhpProxy) {
      return _phpClient.post<Object?>(
        '/ai_proxy.php',
        data: <String, Object?>{
          'endpoint': path,
          'payload': body,
        },
        options: Options(headers: _agentHeaders()),
      );
    }
    return _agentClient.post<Object?>(
      path,
      data: body,
      options: Options(headers: _agentHeaders()),
    );
  }

  Map<String, String> _agentHeaders() {
    if (AppConfig.maduAiApiKey.isEmpty) {
      return const <String, String>{};
    }
    return <String, String>{'x-madu-ai-key': AppConfig.maduAiApiKey};
  }

  Map<String, String> _phpHeaders() {
    return const <String, String>{};
  }

  bool _shouldRetry(int statusCode) {
    return statusCode == 408 || statusCode == 429 || statusCode >= 500;
  }

  Map<String, dynamic> _mapFromUnknown(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    if (value is String) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        if (decoded is Map) {
          return decoded.map((key, val) => MapEntry(key.toString(), val));
        }
      } catch (_) {
        // Keep the original string below so callers can reject non-JSON agent responses.
      }
    }
    return <String, dynamic>{'value': value};
  }

  bool _isNonJsonPayload(Map<String, dynamic> data) {
    return data.length == 1 && data.containsKey('value');
  }
}
