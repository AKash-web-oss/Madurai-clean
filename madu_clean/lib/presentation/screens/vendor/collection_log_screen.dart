import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class CollectionLogScreen extends StatelessWidget {
  const CollectionLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        final totals = _totalsByType(state.collectionStops);
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Collected',
                    value: '${state.totalCollectedKg.toStringAsFixed(0)} kg',
                    icon: Icons.scale_rounded,
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    label: 'CO2 saved',
                    value: '${state.co2SavedKg.toStringAsFixed(1)} kg',
                    icon: Icons.co2_rounded,
                    color: AppColors.deepTeal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.analytics,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 16),
                  _TrendChart(totals: totals),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.collectionLog,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  for (final stop in state.collectionStops)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        stop.collected
                            ? Icons.check_circle_rounded
                            : Icons.pending_actions_rounded,
                        color: stop.collected
                            ? AppColors.emerald
                            : AppColors.saffron,
                      ),
                      title: Text(
                          '${stop.wasteType.label} • ${stop.quantityKg.toStringAsFixed(0)} kg'),
                      subtitle: Text('${stop.area} • ${stop.pickupWindow}'),
                      trailing: StatusChip(
                        label: stop.collected ? 'Done' : 'Open',
                        color: stop.collected
                            ? AppColors.emerald
                            : AppColors.saffron,
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('PDF report generation hook is ready.')),
                      );
                    },
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: Text(l10n.exportPdf),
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 14),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          Text(label),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.totals});

  final Map<WasteListingType, double> totals;

  @override
  Widget build(BuildContext context) {
    final maxValue = totals.values
        .fold<double>(1, (max, value) => value > max ? value : max);
    return Column(
      children: [
        for (final entry in totals.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 108,
                  child: Text(
                    entry.key.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: entry.value / maxValue,
                      minHeight: 12,
                      color: AppColors.emerald,
                      backgroundColor: AppColors.emerald.withOpacity(0.12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${entry.value.toStringAsFixed(0)} kg'),
              ],
            ),
          ),
      ],
    );
  }
}

Map<WasteListingType, double> _totalsByType(List<CollectionStop> stops) {
  final totals = <WasteListingType, double>{};
  for (final stop in stops) {
    totals[stop.wasteType] = (totals[stop.wasteType] ?? 0) + stop.quantityKg;
  }
  return totals;
}
