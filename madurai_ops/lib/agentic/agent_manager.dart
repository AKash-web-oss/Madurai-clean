import 'dart:async';

import 'agent_coordinator.dart';
import 'agent_event_system.dart';
import 'agent_logger.dart';
import 'agent_memory.dart';
import 'agent_models.dart';

class AgentManager {
  AgentManager({
    required AgentCoordinator coordinator,
    AgentEventSystem? eventSystem,
    AgentMemory? memory,
    AgentLogger? logger,
  })  : _coordinator = coordinator,
        _eventSystem = eventSystem ?? AgentEventSystem(),
        memory = memory ?? AgentMemory(),
        logger = logger ?? AgentLogger();

  final AgentCoordinator _coordinator;
  final AgentEventSystem _eventSystem;
  final AgentMemory memory;
  final AgentLogger logger;

  StreamSubscription<AgentEvent>? _subscription;

  AgentCoordinator get coordinator => _coordinator;

  void start() {
    _subscription ??= _eventSystem.stream.listen(_handleEvent);
  }

  Future<void> publish(AgentEvent event) async {
    _eventSystem.publish(event);
  }

  Future<AgentInvocationResult> dispatchNow(AgentEvent event) async {
    logger.info(
      'Dispatching event',
      metadata: <String, Object?>{
        'type': event.type.wireValue,
        'source_ref': event.sourceRef,
      },
    );
    final result = await _coordinator.ingestEvent(event);
    memory.write(
      'events',
      event.type.wireValue,
      result.data,
    );
    if (result.isSuccess) {
      logger.info('Event completed', metadata: <String, Object?>{
        'type': event.type.wireValue,
      });
    } else {
      logger.warn('Event failed', metadata: <String, Object?>{
        'type': event.type.wireValue,
        'status_code': result.statusCode,
      });
    }
    return result;
  }

  Future<void> triggerQueueProcessing({int limit = 8}) async {
    final response = await _coordinator.processQueue(limit: limit);
    memory.write('queue', 'last_process', response.data);
    if (!response.isSuccess) {
      logger.warn('Queue processing returned non-success',
          metadata: <String, Object?>{
            'status_code': response.statusCode,
          });
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _eventSystem.close();
  }

  Future<void> _handleEvent(AgentEvent event) async {
    try {
      await dispatchNow(event);
    } catch (error) {
      logger.error(
        'Agent event dispatch failed',
        metadata: <String, Object?>{
          'type': event.type.wireValue,
          'error': error.toString(),
        },
      );
    }
  }
}
