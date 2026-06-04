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
    final result = await _coordinator.ingestEvent(event);
    memory.write('events', event.type.wireValue, result.data);
    return result;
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
