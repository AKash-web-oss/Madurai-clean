import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class VendorMarketplaceScreen extends StatefulWidget {
  const VendorMarketplaceScreen({super.key});

  @override
  State<VendorMarketplaceScreen> createState() =>
      _VendorMarketplaceScreenState();
}

class _VendorMarketplaceScreenState extends State<VendorMarketplaceScreen> {
  WasteListingType? _typeFilter;
  bool _freeOnly = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        final listings = state.listings.where((listing) {
          final typeMatches =
              _typeFilter == null || listing.type == _typeFilter;
          final freeMatches = !_freeOnly || listing.isFree;
          return typeMatches &&
              freeMatches &&
              listing.status != WasteListingStatus.collected;
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.deepTeal.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: AppColors.deepTeal.withOpacity(0.28),
                          ),
                        ),
                        child: const Icon(Icons.local_shipping_rounded,
                            color: AppColors.deepTeal, size: 38),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.marketplaceFeed,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Tap a large card to request pickup. தமிழ்/English friendly.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<WasteListingType?>(
                    value: _typeFilter,
                    decoration: const InputDecoration(labelText: 'Waste type'),
                    items: [
                      const DropdownMenuItem<WasteListingType?>(
                          child: Text('All types')),
                      ...WasteListingType.values.map(
                        (type) => DropdownMenuItem<WasteListingType?>(
                          value: type,
                          child: Text(type.label),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => _typeFilter = value),
                  ),
                  SwitchListTile.adaptive(
                    value: _freeOnly,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) => setState(() => _freeOnly = value),
                    title: const Text('Free listings only'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final listing in listings)
              _VendorListingCard(listing: listing),
          ],
        );
      },
    );
  }
}

class _VendorListingCard extends StatelessWidget {
  const _VendorListingCard({required this.listing});

  final WasteListing listing;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final requested =
        listing.requestedBy.contains(state.vendorProfile.businessName);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.recycling_rounded,
                      color: AppColors.emerald),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text('${listing.area} • ${listing.pickupWindow}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusChip(
                  label: '${listing.quantityKg.toStringAsFixed(0)} kg',
                  color: AppColors.deepTeal,
                  icon: Icons.scale_rounded,
                ),
                StatusChip(
                  label: listing.isFree
                      ? 'Free'
                      : 'Rs ${listing.price.toStringAsFixed(0)}',
                  color: listing.isFree ? AppColors.emerald : AppColors.saffron,
                  icon: listing.isFree
                      ? Icons.card_giftcard_rounded
                      : Icons.currency_rupee_rounded,
                ),
                const StatusChip(
                  label: '2.4 km away',
                  color: Colors.indigo,
                  icon: Icons.near_me_rounded,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: requested
                        ? null
                        : () => state.sendCollectionRequest(listing),
                    icon: Icon(requested
                        ? Icons.schedule_rounded
                        : Icons.send_rounded),
                    label: Text(requested
                        ? 'Request sent'
                        : AppLocalizations.of(context).sendRequest),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: AppLocalizations.of(context).chat,
                  onPressed: () {},
                  icon: const Icon(Icons.chat_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
