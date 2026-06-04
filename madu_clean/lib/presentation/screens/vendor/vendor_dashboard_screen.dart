import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class VendorDashboardScreen extends StatelessWidget {
  const VendorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        final profile = state.vendorProfile;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _FigmaVendorHero(
              state: state,
              onEdit: () => _showEditProfile(context, profile),
            ),
            Transform.translate(
              offset: const Offset(0, -28),
              child: _FigmaVendorActions(state: state),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: PremiumCard(
                elevated: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            gradient: AppColors.brandGradient,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.storefront_rounded,
                              color: Colors.white, size: 44),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.businessName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: AppColors.emerald,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Vendor command desk - ${profile.vendorType.label}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.outline,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: l10n.save,
                          onPressed: () => _showEditProfile(context, profile),
                          icon: const Icon(Icons.edit_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusChip(
                          label:
                              '${l10n.trustScore} ${profile.trustScore.toStringAsFixed(1)}',
                          color: AppColors.emerald,
                          icon: Icons.star_rounded,
                        ),
                        if (profile.verified)
                          const StatusChip(
                            label: 'Verified Vendor',
                            color: AppColors.deepTeal,
                            icon: Icons.verified_rounded,
                          ),
                        StatusChip(
                          label:
                              '${profile.radiusKm.toStringAsFixed(0)} km radius',
                          color: AppColors.saffron,
                          icon: Icons.radar_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'பேசி வழி கேளுங்கள் - pickup route, market feed, collection log.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.deepTeal,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    icon: Icons.scale_rounded,
                    label: 'Collected',
                    value: '${state.totalCollectedKg.toStringAsFixed(0)} kg',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.co2_rounded,
                    label: 'CO2 saved',
                    value: '${state.co2SavedKg.toStringAsFixed(1)} kg',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PremiumCard(
              elevated: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Accepted waste',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final type in profile.acceptedWasteTypes)
                        StatusChip(
                            label: type.label,
                            color: AppColors.emerald,
                            icon: Icons.check_rounded),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule_rounded, size: 34),
                    title: Text(profile.operatingHours),
                    subtitle: Text(
                        '${profile.vehicleType} - ${profile.contactNumber}'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => state.setVendorIndex(1),
                          icon: const Icon(Icons.dynamic_feed_rounded),
                          label: const Text('Find Waste'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => state.setVendorIndex(2),
                          icon: const Icon(Icons.alt_route_rounded),
                          label: const Text('Route'),
                        ),
                      ),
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

  void _showEditProfile(BuildContext context, VendorProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditProfileSheet(profile: profile),
    );
  }
}

class _FigmaVendorHero extends StatelessWidget {
  const _FigmaVendorHero({required this.state, required this.onEdit});

  final AppState state;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        27,
        MediaQuery.paddingOf(context).top + 28,
        27,
        88,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF18A8E1), Color(0xFF0284C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vendor\nPortal 🚚',
                      style:
                          Theme.of(context).textTheme.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                height: 1.12,
                              ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Manage your\ncollections',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            height: 1.55,
                          ),
                    ),
                  ],
                ),
              ),
              _VendorRoundIcon(
                icon: Icons.trending_up_rounded,
                onTap: () => state.setVendorIndex(3),
              ),
              const SizedBox(width: 12),
              const _VendorRoundIcon(
                icon: Icons.notifications_none_rounded,
                badge: true,
              ),
              const SizedBox(width: 12),
              _VendorRoundIcon(
                icon: Icons.person_outline_rounded,
                onTap: onEdit,
              ),
            ],
          ),
          const SizedBox(height: 38),
          Row(
            children: [
              Expanded(
                child: _VendorMetric(
                  icon: Icons.check_circle_outline_rounded,
                  value: '${state.collectionStops.length}',
                  label: 'Pickups\nToday',
                  accent: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _VendorMetric(
                  icon: Icons.schedule_rounded,
                  value:
                      '${state.collectionStops.where((stop) => !stop.collected).length}',
                  label: 'Pending',
                  accent: AppColors.saffron,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _VendorMetric(
                  icon: Icons.currency_rupee_rounded,
                  value: '₹${(state.totalCollectedKg * 8).round()}',
                  label: 'This\nMonth',
                  accent: const Color(0xFF0EA5E9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VendorRoundIcon extends StatelessWidget {
  const _VendorRoundIcon({
    required this.icon,
    this.badge = false,
    this.onTap,
  });

  final IconData icon;
  final bool badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        if (badge)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFFFF4757),
                border: Border.all(color: Colors.white, width: 2),
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

class _VendorMetric extends StatelessWidget {
  const _VendorMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 164,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.20),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 30),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
          ),
        ],
      ),
    );
  }
}

class _FigmaVendorActions extends StatelessWidget {
  const _FigmaVendorActions({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _VendorActionSpec(
        'Available\nWaste',
        'View listings',
        Icons.inventory_2_outlined,
        const Color(0xFF10B981),
        () => state.setVendorIndex(1),
      ),
      _VendorActionSpec(
        'My Pickups',
        'Scheduled',
        Icons.location_on_outlined,
        const Color(0xFF0EA5E9),
        () => state.setVendorIndex(2),
      ),
      _VendorActionSpec(
        'Analytics',
        'View stats',
        Icons.trending_up_rounded,
        const Color(0xFF06B6D4),
        () => state.setVendorIndex(3),
      ),
      _VendorActionSpec(
        'Impact\nScore',
        'Sustainability',
        Icons.energy_savings_leaf_outlined,
        const Color(0xFF10B981),
        () => state.setVendorIndex(4),
      ),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 27),
      padding: const EdgeInsets.fromLTRB(26, 28, 26, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 28,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: const BoxDecoration(
                  color: Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.flash_on_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick Actions',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  Text(
                    'Manage your operations',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF647083),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          GridView.builder(
            itemCount: actions.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final action = actions[index];
              return Material(
                color: const Color(0xFFFBFCFE),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: action.onTap,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: action.color.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child:
                              Icon(action.icon, color: action.color, size: 32),
                        ),
                        const Spacer(),
                        Text(
                          action.title,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w900,
                                    height: 1.2,
                                  ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          action.subtitle,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFF647083),
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VendorActionSpec {
  const _VendorActionSpec(
      this.title, this.subtitle, this.icon, this.color, this.onTap);

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Icon(icon, color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.outline,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.profile});

  final VendorProfile profile;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _businessController;
  late final TextEditingController _contactController;
  late final TextEditingController _hoursController;
  late final TextEditingController _vehicleController;
  late double _radius;
  late VendorType _vendorType;
  late Set<WasteListingType> _acceptedTypes;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _businessController = TextEditingController(text: profile.businessName);
    _contactController = TextEditingController(text: profile.contactNumber);
    _hoursController = TextEditingController(text: profile.operatingHours);
    _vehicleController = TextEditingController(text: profile.vehicleType);
    _radius = profile.radiusKm;
    _vendorType = profile.vendorType;
    _acceptedTypes = profile.acceptedWasteTypes.toSet();
  }

  @override
  void dispose() {
    _businessController.dispose();
    _contactController.dispose();
    _hoursController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.vendorProfileSetup,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _businessController,
              decoration: const InputDecoration(labelText: 'Business name'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<VendorType>(
              value: _vendorType,
              decoration: const InputDecoration(labelText: 'Vendor type'),
              items: VendorType.values
                  .map((type) =>
                      DropdownMenuItem(value: type, child: Text(type.label)))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _vendorType = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contactController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Contact number'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hoursController,
              decoration: const InputDecoration(labelText: 'Operating hours'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _vehicleController,
              decoration: const InputDecoration(labelText: 'Vehicle type'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.radar_rounded),
                const SizedBox(width: 10),
                Expanded(
                  child: Slider(
                    value: _radius,
                    min: 1,
                    max: 25,
                    divisions: 24,
                    label: '${_radius.toStringAsFixed(0)} km',
                    onChanged: (value) => setState(() => _radius = value),
                  ),
                ),
                Text('${_radius.toStringAsFixed(0)} km'),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Accepted waste types',
                  style: Theme.of(context).textTheme.labelLarge),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in WasteListingType.values)
                  FilterChip(
                    label: Text(type.label),
                    selected: _acceptedTypes.contains(type),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _acceptedTypes.add(type);
                        } else {
                          _acceptedTypes.remove(type);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    context.read<AppState>().updateVendorProfile(
          widget.profile.copyWith(
            businessName: _businessController.text.trim(),
            vendorType: _vendorType,
            contactNumber: _contactController.text.trim(),
            operatingHours: _hoursController.text.trim(),
            radiusKm: _radius,
            vehicleType: _vehicleController.text.trim(),
            acceptedWasteTypes: _acceptedTypes.toList(),
          ),
        );
    Navigator.pop(context);
  }
}
