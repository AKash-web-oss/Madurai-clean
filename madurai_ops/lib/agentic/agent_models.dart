enum AgentEventType {
  maduAiRequested,
  complaintCreated,
  wasteListed,
  vendorMatchRequested,
  recyclingGuidanceRequested,
  communityInsightsRequested,
  routeTick,
  dailyInsightsTick,
  smartBinAlert,
  complaintStatusChanged,
  opsAssignmentRequested,
  opsRouteRequested,
  opsAnalyticsRequested,
  opsSupervisorRequested,
}

extension AgentEventTypeWire on AgentEventType {
  String get wireValue {
    switch (this) {
      case AgentEventType.maduAiRequested:
        return 'madu_ai_requested';
      case AgentEventType.complaintCreated:
        return 'complaint_created';
      case AgentEventType.wasteListed:
        return 'waste_listed';
      case AgentEventType.vendorMatchRequested:
        return 'vendor_match_requested';
      case AgentEventType.recyclingGuidanceRequested:
        return 'recycling_guidance_requested';
      case AgentEventType.communityInsightsRequested:
        return 'community_insights_requested';
      case AgentEventType.routeTick:
        return 'route_tick';
      case AgentEventType.dailyInsightsTick:
        return 'daily_insights_tick';
      case AgentEventType.smartBinAlert:
        return 'smart_bin_alert';
      case AgentEventType.complaintStatusChanged:
        return 'complaint_status_changed';
      case AgentEventType.opsAssignmentRequested:
        return 'ops_assignment_requested';
      case AgentEventType.opsRouteRequested:
        return 'ops_route_requested';
      case AgentEventType.opsAnalyticsRequested:
        return 'ops_analytics_requested';
      case AgentEventType.opsSupervisorRequested:
        return 'ops_supervisor_requested';
    }
  }
}

class AgentEvent {
  const AgentEvent({
    required this.type,
    required this.sourceApp,
    required this.sourceRef,
    this.complaintId,
    this.payload = const <String, Object?>{},
    this.synchronous = true,
  });

  final AgentEventType type;
  final String sourceApp;
  final String sourceRef;
  final String? complaintId;
  final Map<String, Object?> payload;
  final bool synchronous;

  Map<String, Object?> toRequestBody() {
    return <String, Object?>{
      'mode': 'ingest_event',
      'event_type': type.wireValue,
      'source_app': sourceApp,
      'source_ref': sourceRef,
      'complaint_id': complaintId,
      'payload': payload,
      'synchronous': synchronous,
    };
  }
}

class AgentInvocationResult {
  const AgentInvocationResult({
    required this.statusCode,
    required this.data,
  });

  final int statusCode;
  final Map<String, dynamic> data;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;

  String get errorMessage =>
      data['error']?.toString() ?? 'Agent request failed';
}

class AgentApiException implements Exception {
  const AgentApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() {
    if (statusCode == null) {
      return message;
    }
    return '$message (HTTP $statusCode)';
  }
}

class AgentAssistantResult {
  const AgentAssistantResult({
    required this.assistant,
    required this.provider,
    required this.confidence,
    required this.answer,
    required this.recommendations,
    required this.priorityItems,
    required this.raw,
  });

  final String assistant;
  final String provider;
  final double confidence;
  final String answer;
  final List<String> recommendations;
  final List<String> priorityItems;
  final Map<String, dynamic> raw;

  factory AgentAssistantResult.fromMap(Map<String, dynamic> map) {
    final response = _responseMap(map);
    return AgentAssistantResult(
      assistant: map['assistant']?.toString() ?? '',
      provider: map['provider']?.toString() ?? '',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0,
      answer: _firstText(<Object?>[
        response['answer'],
        response['text'],
        response['message'],
        response['output'],
        map['answer'],
        map['text'],
        map['message'],
        map['output'],
        _messageOutput(response['messages']),
        _messageOutput(map['messages']),
      ]),
      recommendations: ((response['recommendations'] as List?) ?? const [])
          .map((value) => value.toString())
          .toList(),
      priorityItems: ((response['priority_items'] as List?) ?? const [])
          .map((value) => value.toString())
          .toList(),
      raw: map,
    );
  }

  static Map<String, dynamic> _responseMap(Map<String, dynamic> map) {
    final direct = _asMap(map['response']);
    if (direct.isNotEmpty) {
      return direct;
    }

    final result = _asMap(map['result']);
    final resultResponse = _asMap(result['response']);
    if (resultResponse.isNotEmpty) {
      return resultResponse;
    }
    if (result.isNotEmpty) {
      return result;
    }

    final data = _asMap(map['data']);
    final dataResponse = _asMap(data['response']);
    if (dataResponse.isNotEmpty) {
      return dataResponse;
    }
    if (data.isNotEmpty) {
      return data;
    }

    return map;
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return const <String, dynamic>{};
  }

  static String _firstText(Iterable<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        return text;
      }
    }
    return '';
  }

  static String _messageOutput(Object? value) {
    if (value is! Iterable) {
      return '';
    }

    for (final item in value.toList().reversed) {
      final map = _asMap(item);
      final text = _firstText(<Object?>[
        map['output'],
        map['content'],
        map['text'],
        map['message'],
        map['answer'],
      ]);
      if (text.isNotEmpty) {
        return text;
      }
    }
    return '';
  }
}

class AgentReport {
  const AgentReport({
    required this.id,
    required this.reportType,
    required this.sourceAgent,
    required this.confidence,
    required this.payload,
    required this.createdAt,
    this.complaintId,
    this.targetProfileId,
  });

  final String id;
  final String? complaintId;
  final String? targetProfileId;
  final String reportType;
  final String sourceAgent;
  final double confidence;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  factory AgentReport.fromMap(Map<String, dynamic> map) {
    return AgentReport(
      id: map['id']?.toString() ?? '',
      complaintId: map['complaint_id']?.toString(),
      targetProfileId: map['target_profile_id']?.toString(),
      reportType: map['report_type']?.toString() ?? '',
      sourceAgent: map['source_agent']?.toString() ?? '',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0,
      payload: (map['payload'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{},
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class AgentTask {
  const AgentTask({
    required this.id,
    required this.taskType,
    required this.sourceAgent,
    required this.priority,
    required this.title,
    required this.detail,
    required this.status,
    required this.createdAt,
    required this.metadata,
    this.complaintId,
    this.assignedWorkerId,
    this.assignedVendorId,
    this.ward,
    this.dueAt,
  });

  final String id;
  final String taskType;
  final String sourceAgent;
  final String? complaintId;
  final String? assignedWorkerId;
  final String? assignedVendorId;
  final String? ward;
  final String priority;
  final String title;
  final String detail;
  final String status;
  final DateTime? dueAt;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  factory AgentTask.fromMap(Map<String, dynamic> map) {
    return AgentTask(
      id: map['id']?.toString() ?? '',
      taskType: map['task_type']?.toString() ?? '',
      sourceAgent: map['source_agent']?.toString() ?? '',
      complaintId: map['complaint_id']?.toString(),
      assignedWorkerId: map['assigned_worker_id']?.toString(),
      assignedVendorId: map['assigned_vendor_id']?.toString(),
      ward: map['ward']?.toString(),
      priority: map['priority']?.toString() ?? 'medium',
      title: map['title']?.toString() ?? '',
      detail: map['detail']?.toString() ?? '',
      status: map['status']?.toString() ?? '',
      dueAt: DateTime.tryParse(map['due_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      metadata: (map['metadata'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{},
    );
  }
}
