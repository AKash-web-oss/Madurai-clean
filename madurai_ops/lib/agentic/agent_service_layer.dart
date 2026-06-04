import 'agent_coordinator.dart';
import 'agent_memory.dart';
import 'agent_models.dart';

class AgentServiceLayer {
  AgentServiceLayer({
    AgentCoordinator? coordinator,
    AgentMemory? memory,
  })  : coordinator = coordinator ?? AgentCoordinator(),
        memory = memory ?? AgentMemory();

  final AgentCoordinator coordinator;
  final AgentMemory memory;

  Future<AgentAssistantResult> askOpsAi({
    required String userId,
    required String message,
    required String mode,
    Map<String, Object?> context = const <String, Object?>{},
  }) async {
    final memoryType = mode == 'admin' ? 'ops_admin_chat' : 'ops_chat';
    final recentMemory = await memory.loadRecent(
      userId: userId,
      memoryType: memoryType,
      limit: 8,
    );
    memory.write(
      'ops_ai:recent_memory',
      userId,
      recentMemory.map((entry) => entry.toMap()).toList(),
    );
    final result = mode == 'admin'
        ? await coordinator.askAdminCopilot(
            userId: userId,
            question: message,
            context: context,
          )
        : await coordinator.askWorkerAssistant(
            userId: userId,
            question: message,
            context: context,
          );
    memory.write('ops_ai:last_answer', userId, result.answer);
    return result;
  }

  Future<AgentInvocationResult> runAssignmentAgent({
    required String taskId,
    required Map<String, Object?> complaintData,
    String wasteType = 'mixed',
    Map<String, Object?> location = const <String, Object?>{},
    String priority = 'medium',
  }) {
    return coordinator.executeOpsTask(
      taskId: taskId,
      complaintData: complaintData,
      wasteType: wasteType,
      location: location,
      priority: priority,
    );
  }

  Future<AgentInvocationResult> runRouteOptimizationAgent({
    required String taskId,
    required Map<String, Object?> complaintData,
    String wasteType = 'mixed',
    Map<String, Object?> location = const <String, Object?>{},
    String priority = 'medium',
  }) {
    return coordinator.executeOpsTask(
      taskId: taskId,
      complaintData: complaintData,
      wasteType: wasteType,
      location: location,
      priority: priority,
    );
  }

  Future<AgentInvocationResult> runAnalyticsAgent({
    required String taskId,
    required Map<String, Object?> complaintData,
    String wasteType = 'mixed',
    Map<String, Object?> location = const <String, Object?>{},
    String priority = 'medium',
  }) {
    return coordinator.executeOpsTask(
      taskId: taskId,
      complaintData: complaintData,
      wasteType: wasteType,
      location: location,
      priority: priority,
    );
  }

  Future<AgentInvocationResult> runSupervisorAgent({
    required String taskId,
    required Map<String, Object?> complaintData,
    String wasteType = 'mixed',
    Map<String, Object?> location = const <String, Object?>{},
    String priority = 'medium',
  }) {
    return coordinator.executeOpsTask(
      taskId: taskId,
      complaintData: complaintData,
      wasteType: wasteType,
      location: location,
      priority: priority,
    );
  }

  Future<AgentInvocationResult> ingestEvent(AgentEvent event) {
    return coordinator.ingestEvent(event);
  }

  Future<void> clearOpsAiMemory({
    required String userId,
    required String mode,
  }) {
    return memory.clearRemote(
      userId: userId,
      memoryType: mode == 'admin' ? 'ops_admin_chat' : 'ops_chat',
    );
  }
}
