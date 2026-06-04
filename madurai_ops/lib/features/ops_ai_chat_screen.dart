import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../agentic/agentic.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/ops_card.dart';
import 'ops_models.dart';
import 'ops_state.dart';

class OpsAiChatScreen extends ConsumerStatefulWidget {
  const OpsAiChatScreen({
    super.key,
    required this.mode,
    required this.onNavigate,
  });

  final String mode;
  final ValueChanged<int> onNavigate;

  @override
  ConsumerState<OpsAiChatScreen> createState() => _OpsAiChatScreenState();
}

class _OpsAiChatScreenState extends ConsumerState<OpsAiChatScreen> {
  final _agents = AgentServiceLayer();
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _speech = stt.SpeechToText();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      author: _MessageAuthor.agent,
      text:
          'I am Ops AI. Speak or type in simple Tamil/English. I can assign workers, optimize routes, accept tasks, complete work, send broadcasts, create alerts, or explain operations.',
    ),
  ];
  bool _busy = false;
  bool _listening = false;

  bool get _isAdmin => widget.mode == 'admin';

  @override
  void dispose() {
    _speech.stop();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final message = (preset ?? _inputController.text).trim();
    if (message.isEmpty || _busy) {
      return;
    }

    _inputController.clear();
    setState(() {
      _messages.add(_ChatMessage(author: _MessageAuthor.user, text: message));
      _busy = true;
    });
    _scrollToBottom();

    try {
      final actionReply = await _runLocalAction(message);
      if (!mounted) {
        return;
      }
      if (actionReply != null) {
        _addAgentMessage(actionReply);
        return;
      }

      final state = ref.read(opsControllerProvider);
      final result = await _agents.askOpsAi(
        userId: _isAdmin ? 'city-admin' : state.currentWorker.id,
        mode: widget.mode,
        message: message,
        context: _contextSnapshot(state),
      );
      _addAgentMessage(
        result.answer.trim().isEmpty
            ? 'Ops AI returned no text, but the agent runtime responded.'
            : result.answer.trim(),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _addAgentMessage(
        'Ops AI is offline or unreachable. Keep Madu AI FastAPI on port 8000 and XAMPP Apache/MySQL running, then try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _toggleVoiceInput() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) {
        setState(() => _listening = false);
      }
      return;
    }
    final available = await _speech.initialize();
    if (!available) {
      if (!mounted) {
        return;
      }
      _addAgentMessage('Voice input is not available on this device.');
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: 'ta_IN',
        listenMode: stt.ListenMode.dictation,
      ),
      onResult: (result) {
        _inputController.text = result.recognizedWords;
        _inputController.selection = TextSelection.collapsed(
          offset: _inputController.text.length,
        );
        if (result.finalResult && mounted) {
          setState(() => _listening = false);
        }
      },
    );
  }

  Future<String?> _runLocalAction(String message) async {
    final normalized = message.toLowerCase();
    final state = ref.read(opsControllerProvider);
    final controller = ref.read(opsControllerProvider.notifier);

    if (_hasAny(normalized, ['dashboard', 'home'])) {
      widget.onNavigate(0);
      return _isAdmin
          ? 'Opened the admin live dashboard.'
          : 'Opened the worker task board.';
    }
    if (_hasAny(normalized, ['route', 'optimize'])) {
      if (_isAdmin) {
        final complaint = _firstOpenComplaint(state);
        if (complaint == null) {
          return 'There are no open complaints to optimize right now.';
        }
        final result = await _executeOpsGraph(complaint);
        return 'Route Optimization Agent ran for ${complaint.id}. Optimized route: ${result.data['optimized_route'] ?? 'available in Ops graph result'}.';
      }
      widget.onNavigate(1);
      return 'Opened the worker route plan.';
    }
    if (_hasAny(normalized, ['workers', 'tracking', 'gps'])) {
      widget.onNavigate(_isAdmin ? 1 : 0);
      return _isAdmin
          ? 'Opened live worker tracking.'
          : 'Opened your task board.';
    }
    if (_hasAny(normalized, ['complaints', 'tickets'])) {
      widget.onNavigate(_isAdmin ? 2 : 0);
      return _isAdmin
          ? 'Opened complaint management.'
          : 'Opened your assigned tickets.';
    }
    if (_hasAny(normalized, ['resources', 'fleet', 'dustbin'])) {
      widget.onNavigate(_isAdmin ? 3 : 3);
      return _isAdmin
          ? 'Opened corporation resources.'
          : 'Opened vehicle check.';
    }
    if (_hasAny(normalized, ['reports', 'analytics'])) {
      widget.onNavigate(_isAdmin ? 4 : 4);
      return _isAdmin
          ? 'Opened reports and analytics.'
          : 'Opened your daily report.';
    }
    if (!_isAdmin && _hasAny(normalized, ['execute', 'status update'])) {
      widget.onNavigate(2);
      return 'Opened task execution and status update.';
    }

    if (_isAdmin && _hasAny(normalized, ['dispatch', 'assign nearest'])) {
      final complaint = _firstOpenComplaint(state);
      if (complaint == null) {
        return 'There are no open complaints to dispatch.';
      }
      final worker = controller.dispatchNearestWorker(complaint.id);
      if (worker == null) {
        return 'No available worker found for ${complaint.id}.';
      }
      final result = await _executeOpsGraph(complaint);
      return 'Assigned ${complaint.id} to ${worker.name}. Ops agents also ran: status ${result.data['status'] ?? 'complete'}.';
    }

    if (_isAdmin && _hasAny(normalized, ['broadcast', 'announce'])) {
      final broadcast = _stripCommand(
        message,
        ['broadcast', 'announce', 'send broadcast'],
      );
      controller.sendBroadcast(
        broadcast.isEmpty
            ? 'Garbage collection update from City Admin.'
            : broadcast,
      );
      return 'Broadcast sent to the operations log.';
    }

    if (!_isAdmin && _hasAny(normalized, ['on duty', 'start duty'])) {
      controller.setDuty(WorkerDutyStatus.onDuty);
      return 'You are marked on duty.';
    }
    if (!_isAdmin && _hasAny(normalized, ['off duty', 'end duty'])) {
      controller.setDuty(WorkerDutyStatus.offDuty);
      return 'You are marked off duty.';
    }
    if (!_isAdmin && _hasAny(normalized, ['accept'])) {
      final task = _firstWorkerTask(state, TaskStatus.assigned);
      if (task == null) {
        return 'No assigned task is waiting for acceptance.';
      }
      controller.acceptTask(task.id);
      return 'Accepted task ${task.id}.';
    }
    if (!_isAdmin && _hasAny(normalized, ['arrived', 'reach'])) {
      final task = _firstActiveWorkerTask(state);
      if (task == null) {
        return 'No active task found to mark arrived.';
      }
      controller.markArrived(task.id);
      return 'Marked ${task.id} as arrived.';
    }
    if (!_isAdmin && _hasAny(normalized, ['start task', 'start work'])) {
      final task = _firstActiveWorkerTask(state);
      if (task == null) {
        return 'No active task found to start.';
      }
      controller.markInProgress(task.id);
      return 'Started work on ${task.id}.';
    }
    if (!_isAdmin && _hasAny(normalized, ['complete', 'finish', 'done'])) {
      final task = _firstActiveWorkerTask(state);
      if (task == null) {
        return 'No active task found to complete.';
      }
      final completed = controller.completeTask(
        task.id,
        note: 'Completed by Ops AI chat command',
      );
      if (!completed) {
        return 'Completion blocked for ${task.id}. Upload an after image first.';
      }
      return 'Completed task ${task.id} and updated the daily report counters.';
    }
    if (!_isAdmin && _hasAny(normalized, ['escalate', 'supervisor alert'])) {
      final task = _firstActiveWorkerTask(state);
      if (task == null) {
        controller.raiseWorkerAlert(
          'Worker requested supervisor support',
          message,
        );
        return 'Supervisor alert sent.';
      }
      controller.escalateTask(task.id, message);
      return 'Escalated ${task.id} to the supervisor.';
    }

    if (_hasAny(
        normalized, ['run ops agents', 'run agents', 'agent workflow'])) {
      final complaint = _firstOpenComplaint(state);
      if (complaint == null) {
        return 'No open complaint is available for the Ops graph.';
      }
      final result = await _executeOpsGraph(complaint);
      return 'Assignment, Route Optimization, Analytics, and Supervisor agents ran for ${complaint.id}. Status: ${result.data['status'] ?? 'complete'}.';
    }

    return null;
  }

  Future<AgentInvocationResult> _executeOpsGraph(OpsComplaint complaint) {
    return _agents.runAssignmentAgent(
      taskId: complaint.id,
      complaintData: <String, Object?>{
        'id': complaint.id,
        'ward': complaint.location.ward,
        'zone': complaint.location.zone,
        'description': complaint.reporterNote,
        'category': complaint.category.label,
        'lat': complaint.location.latitude,
        'lng': complaint.location.longitude,
      },
      wasteType: complaint.category.label,
      location: <String, Object?>{
        'lat': complaint.location.latitude,
        'lng': complaint.location.longitude,
      },
      priority: complaint.priority.name,
    );
  }

  Map<String, Object?> _contextSnapshot(OpsState state) {
    return <String, Object?>{
      'mode': widget.mode,
      'current_worker': state.currentWorker.name,
      'open_complaints': state.openComplaints.length,
      'pending_count': state.pendingCount,
      'escalated_count': state.escalatedCount,
      'active_workers': state.activeWorkerCount,
      'worker_tasks': state.workerTasks.map((task) => task.id).join(', '),
      'available_app_actions':
          'navigate_dashboard, navigate_workers, navigate_complaints, dispatch_nearest_worker, run_ops_graph, set_worker_duty, accept_task, mark_arrived, start_task, complete_task, escalate_task, send_broadcast',
    };
  }

  OpsComplaint? _firstOpenComplaint(OpsState state) {
    for (final complaint in state.openComplaints) {
      if (complaint.status != TaskStatus.completed &&
          complaint.status != TaskStatus.declined) {
        return complaint;
      }
    }
    return null;
  }

  OpsComplaint? _firstWorkerTask(OpsState state, TaskStatus status) {
    for (final task in state.workerTasks) {
      if (task.status == status) {
        return task;
      }
    }
    return null;
  }

  OpsComplaint? _firstActiveWorkerTask(OpsState state) {
    for (final task in state.workerTasks) {
      if (task.status != TaskStatus.completed &&
          task.status != TaskStatus.declined) {
        return task;
      }
    }
    return null;
  }

  String _stripCommand(String message, List<String> commands) {
    var value = message.trim();
    for (final command in commands) {
      value = value.replaceFirst(RegExp(command, caseSensitive: false), '');
    }
    return value.trim().replaceFirst(RegExp(r'^[:\-\s]+'), '');
  }

  bool _hasAny(String value, List<String> needles) {
    return needles.any(value.contains);
  }

  void _addAgentMessage(String text) {
    setState(() {
      _messages.add(_ChatMessage(author: _MessageAuthor.agent, text: text));
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = _isAdmin
        ? const [
            'Dispatch nearest worker',
            'Run Ops agents',
            'Open complaints',
            'Broadcast collection update',
          ]
        : const [
            'Accept my next task',
            'Open route',
            'Mark arrived',
            'Complete task',
          ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            children: [
              OpsCard(
                color: AppColors.navy,
                child: Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.32),
                          width: 1.6,
                        ),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded,
                          color: Colors.white, size: 38),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isAdmin
                                ? 'Ops AI Administrator Agent'
                                : 'Ops AI Worker Agent',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          Text(
                            'Chat, automate tasks, and run the Ops LangGraph.',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.white.withOpacity(0.84),
                                      fontWeight: FontWeight.w800,
                                    ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'தமிழில் பேசலாம். Use mic for route, bin, task, report.',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                    ),
                          ),
                        ],
                      ),
                    ),
                    if (_busy)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final suggestion in suggestions)
                    ActionChip(
                      avatar: const Icon(Icons.touch_app_rounded),
                      label: Text(suggestion),
                      onPressed: _busy ? null : () => _send(suggestion),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (final message in _messages) _MessageBubble(message: message),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    minLines: 1,
                    maxLines: 4,
                    enabled: !_busy,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Speak/type: route, bin, task, report...',
                      prefixIcon: Icon(Icons.support_agent_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: _busy ? null : _toggleVoiceInput,
                  icon: Icon(_listening
                      ? Icons.stop_circle_rounded
                      : Icons.mic_rounded),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: _busy ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.author == _MessageAuthor.user;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isUser ? AppColors.navy : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.black, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black,
                  blurRadius: 0,
                  offset: Offset(3, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                message.text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isUser ? Colors.white : AppColors.ink,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _MessageAuthor { user, agent }

class _ChatMessage {
  const _ChatMessage({required this.author, required this.text});

  final _MessageAuthor author;
  final String text;
}
