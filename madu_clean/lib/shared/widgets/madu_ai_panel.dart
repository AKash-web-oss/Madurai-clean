import 'package:flutter/material.dart';

import '../../agentic/agentic.dart';
import '../../core/theme/app_colors.dart';
import 'premium_card.dart';

class MaduAiPanel extends StatefulWidget {
  const MaduAiPanel({super.key, required this.userId});

  final String userId;

  @override
  State<MaduAiPanel> createState() => _MaduAiPanelState();
}

class _MaduAiPanelState extends State<MaduAiPanel> {
  final _agents = AgentServiceLayer();
  bool _loading = false;
  String _answer =
      'Ask Madu AI for waste segregation, complaint analysis, vendor matching, recycling guidance, and impact insights.';

  Future<void> _askAssistant() async {
    await _run(() async {
      final result = await _agents.askMaduAi(
        userId: widget.userId,
        message: 'How should I separate plastic and food waste before pickup?',
      );
      return result.answer;
    });
  }

  Future<void> _analyzeComplaint() async {
    await _run(() async {
      final result = await _agents.runComplaintAgent(
        userId: widget.userId,
        complaintText:
            'Plastic and food waste are overflowing near Anna Nagar bus stop.',
        location: const <String, Object?>{'lat': 9.9301, 'lng': 78.1476},
      );
      final data = result.data;
      return 'Complaint Agent: ${data['category']} / ${data['severity']}\n'
          'Waste Classification Agent: ${data['waste_type']}\n'
          'Vendor Matching Agent: ${(data['vendors'] as List?)?.length ?? 0} matches\n'
          'Community Insights Agent: ${data['badge']} with ${data['impact_score']} impact points';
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
          answer.trim().isEmpty ? 'Madu AI returned no text.' : answer.trim());
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _answer =
          'Madu AI is offline. Start the FastAPI runtime on port 8000 and XAMPP Apache/MySQL.');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      color: AppColors.emerald,
      borderColor: AppColors.emerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.28)),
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
                      'Madu AI',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      'LangGraph agents powered by Grok and PHP/MySQL data',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withOpacity(0.82),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _answer,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: _loading ? null : _askAssistant,
                icon: const Icon(Icons.chat_bubble_rounded),
                label: const Text('Ask Recycling Assistant'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withOpacity(0.6)),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _loading ? null : _analyzeComplaint,
                icon: const Icon(Icons.psychology_rounded),
                label: const Text('Run Complaint Agents'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withOpacity(0.6)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
