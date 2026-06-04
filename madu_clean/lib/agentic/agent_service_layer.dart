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

  Future<AgentAssistantResult> askMaduAi({
    required String userId,
    required String message,
    Map<String, Object?> context = const <String, Object?>{},
  }) async {
    final recentMemory = await memory.loadRecent(
      userId: userId,
      memoryType: 'citizen_chat',
      limit: 8,
    );
    memory.write(
      'madu_ai:recent_memory',
      userId,
      recentMemory.map((entry) => entry.toMap()).toList(),
    );
    memory.write('madu_ai:last_message', userId, message);
    final result = await coordinator.askCitizenAssistant(
      userId: userId,
      question: message,
      context: context,
    );
    memory.write('madu_ai:last_answer', userId, result.answer);
    return result;
  }

  Future<void> clearMaduAiMemory(String userId) {
    return memory.clearRemote(userId: userId, memoryType: 'citizen_chat');
  }

  Future<AgentInvocationResult> runComplaintAgent({
    required String userId,
    required String complaintText,
    required Map<String, Object?> location,
    String? complaintId,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    return coordinator.analyzeComplaint(
      userId: userId,
      complaintText: complaintText,
      location: <String, Object?>{
        ...location,
        if (context.isNotEmpty) 'context': context,
      },
      complaintId: complaintId,
    );
  }

  Future<AgentInvocationResult> runVendorMatchingAgent({
    required String userId,
    required String listingRef,
    required String description,
    required Map<String, Object?> location,
  }) {
    return coordinator.analyzeComplaint(
      userId: userId,
      complaintText: description,
      location: location,
      complaintId: listingRef,
      sourceType: 'waste_listing',
      listingRef: listingRef,
    );
  }

  Future<AgentAssistantResult> runRecyclingAgent({
    required String userId,
    required String question,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    return askMaduAi(
      userId: userId,
      message: question,
      context: <String, Object?>{
        ...context,
        'agent': 'recycling_guide',
      },
    );
  }

  Future<AgentInvocationResult> runCommunityInsightsAgent() {
    return coordinator.runDailyInsights();
  }

  Future<AgentInvocationResult> ingestEvent(AgentEvent event) {
    return coordinator.ingestEvent(event);
  }
}
