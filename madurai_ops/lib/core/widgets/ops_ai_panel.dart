import 'package:flutter/material.dart';

import '../../agentic/agentic.dart';
import '../theme/app_colors.dart';
import 'ops_card.dart';

class OpsAiPanel extends StatefulWidget {
  const OpsAiPanel({super.key, required this.mode});

  final String mode;

  @override
  State<OpsAiPanel> createState() => _OpsAiPanelState();
}

class _OpsAiPanelState extends State<OpsAiPanel> {
  final _agents = AgentServiceLayer();
  bool _loading = false;
  String _answer =
      'Ops AI can assist workers, assign tasks, optimize routes, update analytics, and flag supervisor escalations.';

  Future<void> _askAssistant() async {
    await _run(() async {
      final result = await _agents.askOpsAi(
        userId: widget.mode == 'admin' ? 'city-admin' : 'worker-101',
        mode: widget.mode,
        message: widget.mode == 'admin'
            ? 'What should I prioritize in today\'s sanitation dashboard?'
            : 'How should I handle a high priority plastic waste pickup safely?',
      );
      return result.answer;
    });
  }

  Future<void> _runOpsGraph() async {
    await _run(() async {
      final result = await _agents.runAssignmentAgent(
        taskId: 'demo-ops-${DateTime.now().millisecondsSinceEpoch}',
        complaintData: const <String, Object?>{
          'id': 'MM-2412',
          'ward': 'Central Zone',
          'description': 'Overflowing mixed waste near Town Hall Road',
          'lat': 9.9252,
          'lng': 78.1198,
        },
        wasteType: 'mixed',
        location: const <String, Object?>{'lat': 9.9252, 'lng': 78.1198},
        priority: 'high',
      );
      final data = result.data;
      return 'Assignment Agent: ${(data['assigned_worker'] as Map?)?['name'] ?? 'review needed'}\n'
          'Route Optimization Agent: ${data['optimized_route']}\n'
          'Analytics Agent: ${(data['analytics_update'] as Map?)?['log_status'] ?? 'pending'}\n'
          'Supervisor Agent: ${data['status']}';
    });
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() => _loading = true);
    try {
      final answer = await action();
      if (!mounted) {
        return;
      }
      setState(() => _answer =
          answer.trim().isEmpty ? 'Ops AI returned no text.' : answer.trim());
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _answer =
          'Ops AI is offline. Start Madu AI FastAPI on port 8000 and XAMPP Apache/MySQL.');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      color: AppColors.primaryFixed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.black, width: 2),
                ),
                child:
                    const Icon(Icons.auto_awesome_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ops AI',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      'LangGraph + Grok over PHP/MySQL operations data',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _answer,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.ink,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _loading ? null : _askAssistant,
                icon: const Icon(Icons.support_agent_rounded),
                label: Text(widget.mode == 'admin'
                    ? 'Ask Supervisor Agent'
                    : 'Ask Worker Assistant'),
              ),
              OutlinedButton.icon(
                onPressed: _loading ? null : _runOpsGraph,
                icon: const Icon(Icons.route_rounded),
                label: const Text('Run Ops Agents'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
