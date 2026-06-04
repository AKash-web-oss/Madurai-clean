import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class CitizenMarketplaceScreen extends StatelessWidget {
  const CitizenMarketplaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            PremiumCard(
              child: Row(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.compost_rounded,
                        color: Colors.white, size: 42),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.organicMarketplace,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Post kitchen, garden, food, and recyclable waste for nearby vendors.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'தானம் செய்யுங்கள் - vendors will collect.',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.deepTeal,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _showListingSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create waste listing'),
            ),
            const SizedBox(height: 18),
            for (final listing in state.listings)
              _ListingCard(listing: listing),
          ],
        );
      },
    );
  }

  void _showListingSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _CreateListingSheet(),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing});

  final WasteListing listing;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final statusColor = switch (listing.status) {
      WasteListingStatus.open => AppColors.emerald,
      WasteListingStatus.requested => AppColors.saffron,
      WasteListingStatus.matched => AppColors.deepTeal,
      WasteListingStatus.collected => Colors.indigo,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.eco_rounded, color: statusColor),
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
                      Text(
                        '${listing.quantityKg.toStringAsFixed(0)} kg • ${listing.area} • ${listing.pickupWindow}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: listing.status.name,
                  color: statusColor,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusChip(
                  label: listing.isFree
                      ? 'Free to collect'
                      : 'Rs ${listing.price.toStringAsFixed(0)}',
                  color: listing.isFree ? AppColors.emerald : AppColors.saffron,
                  icon: listing.isFree
                      ? Icons.card_giftcard_rounded
                      : Icons.currency_rupee_rounded,
                ),
                if (listing.requestedBy.isNotEmpty)
                  StatusChip(
                    label: '${listing.requestedBy.length} vendor request',
                    color: AppColors.deepTeal,
                    icon: Icons.handshake_rounded,
                  ),
              ],
            ),
            if (listing.requestedBy.isNotEmpty) ...[
              const SizedBox(height: 14),
              for (final vendor in listing.requestedBy)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const CircleAvatar(child: Icon(Icons.storefront_rounded)),
                  title: Text(vendor),
                  subtitle:
                      const Text('Verified vendor • Chat enabled after match'),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Chat',
                        onPressed: () {},
                        icon: const Icon(Icons.chat_rounded),
                      ),
                      IconButton.filled(
                        tooltip: 'Accept',
                        onPressed: () => state.acceptVendorRequest(listing.id),
                        icon: const Icon(Icons.check_rounded),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CreateListingSheet extends StatefulWidget {
  const _CreateListingSheet();

  @override
  State<_CreateListingSheet> createState() => _CreateListingSheetState();
}

class _CreateListingSheetState extends State<_CreateListingSheet> {
  final _quantityController = TextEditingController(text: '10');
  final _priceController = TextEditingController(text: '0');
  final _pickupController = TextEditingController(text: 'Today evening');
  WasteListingType _type = WasteListingType.kitchenWaste;
  bool _isFree = true;

  @override
  void dispose() {
    _quantityController.dispose();
    _priceController.dispose();
    _pickupController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Create organic waste listing',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<WasteListingType>(
            value: _type,
            decoration: const InputDecoration(labelText: 'Waste type'),
            items: WasteListingType.values
                .take(5)
                .map((type) =>
                    DropdownMenuItem(value: type, child: Text(type.label)))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _type = value);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _quantityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Quantity in kg'),
          ),
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            value: _isFree,
            contentPadding: EdgeInsets.zero,
            onChanged: (value) => setState(() => _isFree = value),
            title: const Text('Free to collect'),
          ),
          if (!_isFree)
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Selling price'),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _pickupController,
            decoration:
                const InputDecoration(labelText: 'Preferred pickup time'),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.publish_rounded),
            label: const Text('Post listing'),
          ),
        ],
      ),
    );
  }

  void _save() {
    context.read<AppState>().addOrganicWasteListing(
          type: _type,
          quantityKg: double.tryParse(_quantityController.text) ?? 10,
          isFree: _isFree,
          price: double.tryParse(_priceController.text) ?? 0,
          pickupWindow: _pickupController.text,
        );
    Navigator.pop(context);
  }
}
