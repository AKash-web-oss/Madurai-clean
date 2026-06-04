import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../state/app_state.dart';

class ComplaintReportScreen extends StatefulWidget {
  const ComplaintReportScreen({super.key});

  @override
  State<ComplaintReportScreen> createState() => _ComplaintReportScreenState();
}

class _ComplaintReportScreenState extends State<ComplaintReportScreen> {
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final _speech = stt.SpeechToText();
  ComplaintCategory _category = ComplaintCategory.garbage;
  XFile? _photo;
  bool _highPriority = false;
  bool _listening = false;

  @override
  void dispose() {
    _speech.stop();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        PremiumCard(
          elevated: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Report Waste',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Take a photo, speak in Tamil or English, and submit. Madu AI will classify and route it through the PHP/MySQL backend.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.outline,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withOpacity(0.86),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.record_voice_over_rounded,
                          color: AppColors.deepTeal, size: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'பேசி சொல்லுங்கள்: குப்பை எங்கே உள்ளது?',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppColors.deepTeal,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _PhotoCaptureCard(
                photoName: _photo?.name,
                onCamera: () => _pickPhoto(ImageSource.camera),
                onGallery: () => _pickPhoto(ImageSource.gallery),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.category,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final category in ComplaintCategory.values)
                    _CategoryChoice(
                      category: category,
                      selected: category == _category,
                      onTap: () => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 6,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  labelText: l10n.description,
                  hintText: 'Example: Garbage pile near the tea shop entrance.',
                  prefixIcon: const Icon(Icons.notes_rounded),
                  suffixIcon: IconButton(
                    tooltip: _listening ? 'Stop voice input' : 'Voice input',
                    onPressed: _toggleVoiceInput,
                    icon: Icon(_listening
                        ? Icons.stop_circle_rounded
                        : Icons.mic_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _highPriority,
                onChanged: (value) => setState(() => _highPriority = value),
                title: const Text('Emergency escalation'),
                subtitle: const Text(
                    'Use for hospital waste, chemical spills, or large illegal dumping.'),
                secondary: const Icon(Icons.priority_high_rounded,
                    color: AppColors.danger, size: 34),
              ),
              const SizedBox(height: 12),
              _LocationPreview(label: l10n.locationPinned),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(l10n.submit),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 78);
    if (picked != null && mounted) {
      setState(() => _photo = picked);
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

    final messenger = ScaffoldMessenger.of(context);
    final locale = context.read<AppState>().locale.languageCode == 'ta'
        ? 'ta_IN'
        : 'en_IN';
    final available = await _speech.initialize();
    if (!available) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Voice input is not available.')),
      );
      return;
    }

    setState(() => _listening = true);
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: locale,
        listenMode: stt.ListenMode.dictation,
      ),
      onResult: (result) {
        _descriptionController.text = result.recognizedWords;
        _descriptionController.selection = TextSelection.collapsed(
          offset: _descriptionController.text.length,
        );
        if (result.finalResult && mounted) {
          setState(() => _listening = false);
        }
      },
    );
  }

  void _submit() {
    final complaint = context.read<AppState>().submitComplaint(
          category: _category,
          description: _descriptionController.text,
          photoPath: _photo?.path,
          priority:
              _highPriority ? ComplaintPriority.high : ComplaintPriority.normal,
        );
    _descriptionController.clear();
    setState(() {
      _photo = null;
      _highPriority = false;
    });
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${AppLocalizations.of(context).ticketCreated}: ${complaint.id}',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text(complaint.description),
            const SizedBox(height: 18),
            for (final status in ComplaintStatus.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  complaint.statusTrail.contains(status)
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: complaint.statusTrail.contains(status)
                      ? AppColors.emerald
                      : Theme.of(context).colorScheme.outline,
                ),
                title: Text(status.label),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhotoCaptureCard extends StatelessWidget {
  const _PhotoCaptureCard({
    required this.photoName,
    required this.onCamera,
    required this.onGallery,
  });

  final String? photoName;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoName != null;
    return Semantics(
      label: hasPhoto ? 'Photo attached' : 'Take photo of waste',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow.withOpacity(0.82),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: hasPhoto ? AppColors.emerald : AppColors.outlineVariant,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 190,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.74),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      hasPhoto
                          ? Icons.check_circle_rounded
                          : Icons.photo_camera_rounded,
                      color: hasPhoto ? AppColors.emerald : AppColors.deepTeal,
                      size: 72,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      hasPhoto ? photoName! : 'Take Photo',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasPhoto
                          ? 'Photo attached for complaint analysis'
                          : 'Capture visible waste before submitting',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.outline,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onCamera,
                      icon: const Icon(Icons.photo_camera_rounded),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onGallery,
                      icon: const Icon(Icons.photo_library_rounded),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ComplaintCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.emerald : AppColors.outline;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer.withOpacity(0.13)
              : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.emerald : AppColors.outlineVariant,
            width: selected ? 2 : 1.4,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_categoryIcon(category), color: color, size: 30),
              const SizedBox(width: 10),
              Text(
                category.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationPreview extends StatelessWidget {
  const _LocationPreview({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      elevated: false,
      color: AppColors.secondaryContainer.withOpacity(0.62),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: const Icon(Icons.location_pin, color: AppColors.emerald),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.emerald,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Current GPS location, Madurai',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.outline,
                      ),
                ),
              ],
            ),
          ),
          const Icon(Icons.map_rounded, color: AppColors.deepTeal),
        ],
      ),
    );
  }
}

IconData _categoryIcon(ComplaintCategory category) {
  switch (category) {
    case ComplaintCategory.garbage:
      return Icons.delete_rounded;
    case ComplaintCategory.drain:
      return Icons.water_drop_rounded;
    case ComplaintCategory.constructionWaste:
      return Icons.construction_rounded;
    case ComplaintCategory.deadAnimal:
      return Icons.pets_rounded;
    case ComplaintCategory.openDefecation:
      return Icons.warning_amber_rounded;
    case ComplaintCategory.stagnantWater:
      return Icons.waves_rounded;
    case ComplaintCategory.openBurning:
      return Icons.local_fire_department_rounded;
    case ComplaintCategory.other:
      return Icons.warning_rounded;
  }
}
