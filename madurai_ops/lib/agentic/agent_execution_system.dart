import 'dart:async';

import 'agent_event_system.dart';
import 'agent_logger.dart';
import 'agent_memory.dart';
import 'agent_models.dart';
import 'agent_service_layer.dart';

class AgentExecutionSnapshot {
  const AgentExecutionSnapshot({
    required this.event,
    required this.result,
    required this.completedAt,
  });

  final AgentEvent event;
  final AgentInvocationResult result;
  final DateTime completedAt;
}

class AgentExecutionSystem {
  AgentExecutionSystem({
    AgentServiceLayer? serviceLayer,
    AgentEventSystem? eventSystem,
    AgentMemory? memory,
    AgentLogger? logger,
  })  : serviceLayer = serviceLayer ?? AgentServiceLayer(),
        _eventSystem = eventSystem ?? AgentEventSystem(),
        memory = memory ?? AgentMemory(),
        logger = logger ?? AgentLogger();

  factory AgentExecutionSystem.ops() => AgentExecutionSystem();

  final AgentServiceLayer serviceLayer;
  final AgentEventSystem _eventSystem;
  final AgentMemory memory;
  final AgentLogger logger;
  final StreamController<AgentExecutionSnapshot> _results =
      StreamController<AgentExecutionSnapshot>.broadcast();

  StreamSubscription<AgentEvent>? _subscription;

  Stream<AgentEvent> get events => _eventSystem.stream;

  Stream<AgentExecutionSnapshot> get results => _results.stream;

  void start() {
    _subscription ??= _eventSystem.stream.listen(_handleEvent);
  }

  Future<void> publish(AgentEvent event) async {
    logger.info(
      'Agent event published',
      metadata: <String, Object?>{
        'type': event.type.wireValue,
        'source_ref': event.sourceRef,
      },
    );
    _eventSystem.publish(event);
  }

  Future<AgentInvocationResult> dispatchNow(AgentEvent event) async {
    final result = await _dispatch(event);
    memory.write('events', event.sourceRef, result.data);
    if (!_results.isClosed) {
      _results.add(
        AgentExecutionSnapshot(
          event: event,
          result: result,
          completedAt: DateTime.now(),
        ),
      );
    }
    return result;
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _eventSystem.close();
    await _results.close();
  }

  Future<void> _handleEvent(AgentEvent event) async {
    try {
      await dispatchNow(event);
    } catch (error) {
      logger.error(
        'Agent event dispatch failed',
        metadata: <String, Object?>{
          'type': event.type.wireValue,
          'source_ref': event.sourceRef,
          'error': error.toString(),
        },
      );
    }
  }

  Future<AgentInvocationResult> _dispatch(AgentEvent event) {
    final payload = event.payload;
    switch (event.type) {
      case AgentEventType.opsAssignmentRequested:
        return serviceLayer.runAssignmentAgent(
          taskId: event.sourceRef,
          complaintData: _complaintData(payload),
          wasteType: payload['waste_type']?.toString() ?? 'mixed',
          location: _locationFromPayload(payload),
          priority: payload['priority']?.toString() ?? 'medium',
        );
      case AgentEventType.opsRouteRequested:
      case AgentEventType.routeTick:
        return serviceLayer.runRouteOptimizationAgent(
          taskId: event.sourceRef,
          complaintData: _complaintData(payload),
          wasteType: payload['waste_type']?.toString() ?? 'mixed',
          location: _locationFromPayload(payload),
          priority: payload['priority']?.toString() ?? 'medium',
        );
      case AgentEventType.opsAnalyticsRequested:
        return serviceLayer.runAnalyticsAgent(
          taskId: event.sourceRef,
          complaintData: _complaintData(payload),
          wasteType: payload['waste_type']?.toString() ?? 'mixed',
          location: _locationFromPayload(payload),
          priority: payload['priority']?.toString() ?? 'medium',
        );
      case AgentEventType.opsSupervisorRequested:
        return serviceLayer.runSupervisorAgent(
          taskId: event.sourceRef,
          complaintData: _complaintData(payload),
          wasteType: payload['waste_type']?.toString() ?? 'mixed',
          location: _locationFromPayload(payload),
          priority: payload['priority']?.toString() ?? 'medium',
        );
      case AgentEventType.maduAiRequested:
      case AgentEventType.complaintCreated:
      case AgentEventType.wasteListed:
      case AgentEventType.vendorMatchRequested:
      case AgentEventType.recyclingGuidanceRequested:
      case AgentEventType.communityInsightsRequested:
      case AgentEventType.dailyInsightsTick:
      case AgentEventType.smartBinAlert:
      case AgentEventType.complaintStatusChanged:
        return serviceLayer.ingestEvent(event);
    }
  }

  Map<String, Object?> _complaintData(Map<String, Object?> payload) {
    final nested = payload['complaint_data'];
    if (nested is Map) {
      return nested.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, Object?>{
      'id': payload['complaint_id'] ?? payload['id'],
      'description': payload['description'],
      'category': payload['category'],
      'ward': payload['ward'],
      'zone': payload['zone'],
      'lat': payload['lat'] ?? payload['latitude'],
      'lng': payload['lng'] ?? payload['longitude'],
    };
  }

  Map<String, Object?> _locationFromPayload(Map<String, Object?> payload) {
    final nested = payload['location'];
    if (nested is Map) {
      return nested.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, Object?>{
      if (payload['lat'] != null) 'lat': payload['lat'],
      if (payload['lng'] != null) 'lng': payload['lng'],
      if (payload['latitude'] != null) 'latitude': payload['latitude'],
      if (payload['longitude'] != null) 'longitude': payload['longitude'],
      if (payload['ward'] != null) 'ward': payload['ward'],
      if (payload['zone'] != null) 'zone': payload['zone'],
    };
  }
}
