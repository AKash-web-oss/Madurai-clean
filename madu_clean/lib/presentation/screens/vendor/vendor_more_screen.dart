import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class VendorMoreScreen extends StatelessWidget {
  const VendorMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.trustScore,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.saffron, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${state.vendorProfile.trustScore.toStringAsFixed(1)} / 5.0',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const Text(
                                'Top-rated vendors receive verified placement in marketplace results.'),
                          ],
                        ),
                      ),
                      if (state.vendorProfile.verified)
                        const StatusChip(
                          label: 'Certified',
                          color: AppColors.deepTeal,
                          icon: Icons.verified_rounded,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tenderBoard,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  for (final tender in state.tenders)
                    _TenderTile(tender: tender),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.chat,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TemplateChip(text: "I'll arrive in 30 mins"),
                      _TemplateChip(text: 'Is the waste ready?'),
                      _TemplateChip(text: 'Pickup complete. Thank you!'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TenderTile extends StatelessWidget {
  const _TenderTile({required this.tender});

  final Tender tender;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tender.title,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(tender.description),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip(
                    label: '${tender.quantityKg.toStringAsFixed(0)} kg',
                    color: AppColors.deepTeal,
                    icon: Icons.scale_rounded,
                  ),
                  StatusChip(
                    label: '${tender.bids} bids',
                    color: AppColors.saffron,
                    icon: Icons.gavel_rounded,
                  ),
                  StatusChip(
                    label: tender.schedule,
                    color: AppColors.emerald,
                    icon: Icons.event_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Bid draft opened for ${tender.id}.')),
                  );
                },
                icon: const Icon(Icons.gavel_rounded),
                label: Text(AppLocalizations.of(context).bidNow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplateChip extends StatelessWidget {
  const _TemplateChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.quickreply_rounded, size: 18),
      label: Text(text),
      onPressed: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Template selected: $text')),
        );
      },
    );
  }
}
