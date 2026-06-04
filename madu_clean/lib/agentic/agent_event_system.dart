import 'dart:async';

import 'agent_models.dart';

class AgentEventSystem {
  AgentEventSystem();

  final StreamController<AgentEvent> _controller =
      StreamController<AgentEvent>.broadcast();

  Stream<AgentEvent> get stream => _controller.stream;

  void publish(AgentEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  Future<void> close() async {
    await _controller.close();
  }
}
