import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../agentic/agentic.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../state/app_state.dart';

enum MaduAiChatRole { citizen, vendor }

class MaduAiChatScreen extends StatefulWidget {
  const MaduAiChatScreen({super.key, required this.role});

  final MaduAiChatRole role;

  @override
  State<MaduAiChatScreen> createState() => _MaduAiChatScreenState();
}

class _MaduAiChatScreenState extends State<MaduAiChatScreen> {
  final _agents = AgentServiceLayer();
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _speech = stt.SpeechToText();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      author: _MessageAuthor.agent,
      text:
          'I am Madu AI. Speak or type in Tamil/English. I can report waste, mark pickup ready, open map, find vendors, explain segregation, or help with recycling.',
    ),
  ];
  bool _busy = false;
  bool _listening = false;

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

    final state = context.read<AppState>();
    try {
      final actionReply = await _runLocalAction(message, state);
      if (!mounted) {
        return;
      }
      if (actionReply != null) {
        _addAgentMessage(actionReply);
        return;
      }

      final result = await _agents.askMaduAi(
        userId: state.selectedDemoProfileName,
        message: message,
        context: <String, Object?>{
          'role': widget.role.name,
          'selected_profile': state.selectedDemoProfileName,
          'green_points': state.greenPointsBalance,
          'active_complaints': state.unresolvedComplaints,
          'vendor': state.vendorProfile.businessName,
          'available_app_actions':
              'submit_complaint, mark_waste_ready, open_map, open_marketplace, open_activity, open_vendor_feed, open_vendor_route, open_collection_log',
        },
      );
      _addAgentMessage(
        result.answer.trim().isEmpty
            ? 'Madu AI returned no text, but the agent runtime responded.'
            : result.answer.trim(),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _addAgentMessage(
        'Madu AI is offline or unreachable. Keep FastAPI on port 8000 and XAMPP Apache/MySQL running, then try again.',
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
    final locale = context.read<AppState>().locale.languageCode == 'ta'
        ? 'ta_IN'
        : 'en_IN';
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
        localeId: locale,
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

  Future<String?> _runLocalAction(String message, AppState state) async {
    final normalized = message.toLowerCase();

    if (_hasAny(normalized, ['waste ready', 'ready for pickup', 'ready'])) {
      state.markWasteReady();
      return 'Done. I marked your waste as ready for collection and added Green Points.';
    }

    if (_hasAny(normalized, ['emergency', 'urgent', 'sos', 'danger'])) {
      state.triggerEmergencyAlert();
      final result = await _agents.runComplaintAgent(
        userId: state.selectedDemoProfileName,
        complaintText: message,
        location: const <String, Object?>{'lat': 9.9252, 'lng': 78.1198},
      );
      return 'Emergency alert created and sent to the agent workflow. Agent status: ${result.data['severity'] ?? 'high priority'}.';
    }

    if (_hasAny(normalized, ['report', 'complaint', 'garbage', 'dumping'])) {
      final complaint = state.submitComplaint(
        category: _categoryFromText(normalized),
        description: message,
        priority:
            _hasAny(normalized, ['urgent', 'emergency', 'danger', 'hospital'])
                ? ComplaintPriority.high
                : ComplaintPriority.normal,
      );
      final result = await _agents.runComplaintAgent(
        userId: state.selectedDemoProfileName,
        complaintId: complaint.id,
        complaintText: complaint.description,
        location: const <String, Object?>{'lat': 9.9252, 'lng': 78.1198},
      );
      return 'Complaint ${complaint.id} created. LangGraph analyzed it as ${result.data['category'] ?? complaint.category.label}, severity ${result.data['severity'] ?? complaint.priority.name}, waste type ${result.data['waste_type'] ?? 'mixed'}.';
    }

    if (widget.role == MaduAiChatRole.citizen) {
      if (_hasAny(normalized, ['map', 'track', 'location'])) {
        state.setCitizenIndex(2);
        return 'Opening the live complaint map.';
      }
      if (_hasAny(normalized, ['market', 'vendor', 'sell', 'organic'])) {
        state.setCitizenIndex(3);
        return 'Opening the organic marketplace.';
      }
      if (_hasAny(normalized, ['activity', 'points', 'badge', 'profile'])) {
        state.setCitizenIndex(4);
        return 'Opening your activity and points dashboard.';
      }
      if (_hasAny(normalized, ['report screen', 'open report'])) {
        state.setCitizenIndex(1);
        return 'Opening the report waste screen.';
      }
    } else {
      if (_hasAny(normalized, ['feed', 'marketplace', 'waste listings'])) {
        state.setVendorIndex(1);
        return 'Opening the vendor marketplace feed.';
      }
      if (_hasAny(normalized, ['route', 'pickup route', 'planner'])) {
        state.setVendorIndex(2);
        return 'Opening the vendor route planner.';
      }
      if (_hasAny(normalized, ['log', 'collection log', 'collections'])) {
        state.setVendorIndex(3);
        return 'Opening the collection log.';
      }
      if (_hasAny(normalized, ['profile', 'settings', 'more'])) {
        state.setVendorIndex(4);
        return 'Opening vendor profile tools.';
      }
    }

    return null;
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

  bool _hasAny(String value, List<String> needles) {
    return needles.any(value.contains);
  }

  ComplaintCategory _categoryFromText(String value) {
    if (_hasAny(value, ['drain', 'sewage', 'water logging'])) {
      return ComplaintCategory.drain;
    }
    if (_hasAny(value, ['construction', 'debris', 'rubble'])) {
      return ComplaintCategory.constructionWaste;
    }
    if (_hasAny(value, ['dead animal', 'animal'])) {
      return ComplaintCategory.deadAnimal;
    }
    if (_hasAny(value, ['defecation', 'toilet'])) {
      return ComplaintCategory.openDefecation;
    }
    if (_hasAny(value, ['stagnant', 'mosquito', 'water'])) {
      return ComplaintCategory.stagnantWater;
    }
    if (_hasAny(value, ['burning', 'smoke', 'fire'])) {
      return ComplaintCategory.openBurning;
    }
    if (_hasAny(value, ['other', 'danger', 'chemical', 'hospital'])) {
      return ComplaintCategory.other;
    }
    return ComplaintCategory.garbage;
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = widget.role == MaduAiChatRole.citizen
        ? const [
            'Report garbage near bus stop',
            'Mark waste ready',
            'Open complaint map',
            'How to segregate plastic?',
          ]
        : const [
            'Open vendor feed',
            'Open pickup route',
            'Show collection log',
            'Find organic waste vendors',
          ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            children: [
              PremiumCard(
                elevated: false,
                color: AppColors.nightNavy,
                borderColor: Colors.white.withOpacity(0.36),
                child: Row(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(24),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.3)),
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
                            widget.role == MaduAiChatRole.citizen
                                ? 'Madu AI Citizen Agent'
                                : 'Madu AI Vendor Agent',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          Text(
                            'Chat, automate app actions, and run LangGraph workflows.',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.white.withOpacity(0.82),
                                      fontWeight: FontWeight.w700,
                                    ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'தமிழில் பேசலாம். Press mic and say your issue.',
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
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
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
                      hintText: 'Speak or type: குப்பை புகார் சொல்லுங்கள்...',
                      prefixIcon: Icon(Icons.chat_bubble_rounded),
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
    final color = isUser ? AppColors.deepTeal : Colors.white;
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
              color: color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isUser ? AppColors.deepTeal : AppColors.outlineVariant,
                width: 1.4,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                message.text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isUser ? Colors.white : AppColors.ink,
                      height: 1.4,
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
