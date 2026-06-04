import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class ComplaintMapScreen extends StatefulWidget {
  const ComplaintMapScreen({super.key});

  @override
  State<ComplaintMapScreen> createState() => _ComplaintMapScreenState();
}

class _ComplaintMapScreenState extends State<ComplaintMapScreen> {
  ComplaintDashboardFilter _lifecycleFilter = ComplaintDashboardFilter.all;
  ComplaintStatus? _statusFilter;
  ComplaintCategory? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        final complaints = state.complaints.where((complaint) {
          final lifecycleMatches = switch (_lifecycleFilter) {
            ComplaintDashboardFilter.active => complaint.isActive,
            ComplaintDashboardFilter.completed => complaint.isCompleted,
            ComplaintDashboardFilter.all => true,
          };
          final statusMatches =
              _statusFilter == null || complaint.status == _statusFilter;
          final categoryMatches =
              _categoryFilter == null || complaint.category == _categoryFilter;
          return lifecycleMatches && statusMatches && categoryMatches;
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _FilterPanel(
              lifecycleFilter: _lifecycleFilter,
              statusFilter: _statusFilter,
              categoryFilter: _categoryFilter,
              onLifecycleChanged: (filter) =>
                  setState(() => _lifecycleFilter = filter),
              onStatusChanged: (status) =>
                  setState(() => _statusFilter = status),
              onCategoryChanged: (category) =>
                  setState(() => _categoryFilter = category),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 360,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: _supportsGoogleMaps
                    ? _GoogleComplaintMap(
                        complaints: complaints,
                        vendors: state.vendorLocations,
                        recyclingCenters: state.recyclingCenters,
                      )
                    : _FallbackComplaintMap(
                        complaints: complaints,
                        vendors: state.vendorLocations,
                        recyclingCenters: state.recyclingCenters,
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.liveComplaintMap,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            for (final complaint in complaints)
              _ComplaintListTile(complaint: complaint),
          ],
        );
      },
    );
  }
}

class _GoogleComplaintMap extends StatelessWidget {
  const _GoogleComplaintMap({
    required this.complaints,
    required this.vendors,
    required this.recyclingCenters,
  });

  final List<WasteComplaint> complaints;
  final List<CityVendorLocation> vendors;
  final List<RecyclingCenter> recyclingCenters;

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: const CameraPosition(
        target: LatLng(9.9252, 78.1198),
        zoom: 13.2,
      ),
      myLocationButtonEnabled: true,
      zoomControlsEnabled: false,
      markers: {
        for (final complaint in complaints)
          Marker(
            markerId: MarkerId(complaint.id),
            position: LatLng(
                complaint.location.latitude, complaint.location.longitude),
            infoWindow: InfoWindow(
              title: '${complaint.id} - ${complaint.status.label}',
              snippet: complaint.category.label,
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
                _statusHue(complaint.status)),
          ),
        for (final vendor in vendors)
          Marker(
            markerId: MarkerId(vendor.id),
            position:
                LatLng(vendor.location.latitude, vendor.location.longitude),
            infoWindow: InfoWindow(
              title: vendor.name,
              snippet: 'Vendor - ${vendor.wasteType} - ${vendor.rating}',
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure),
          ),
        for (final center in recyclingCenters)
          Marker(
            markerId: MarkerId(center.id),
            position:
                LatLng(center.location.latitude, center.location.longitude),
            infoWindow: InfoWindow(
              title: center.name,
              snippet: 'Recycling - ${center.acceptedWasteTypes}',
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen),
          ),
      },
    );
  }
}

class _FallbackComplaintMap extends StatelessWidget {
  const _FallbackComplaintMap({
    required this.complaints,
    required this.vendors,
    required this.recyclingCenters,
  });

  final List<WasteComplaint> complaints;
  final List<CityVendorLocation> vendors;
  final List<RecyclingCenter> recyclingCenters;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter:
                  _MapGridPainter(Theme.of(context).colorScheme.outlineVariant),
            ),
          ),
          for (var index = 0; index < complaints.length; index++)
            Positioned(
              left: 42.0 + (index * 86) % 230,
              top: 64.0 + (index * 78) % 220,
              child: _MapPin(complaint: complaints[index]),
            ),
          for (var index = 0; index < vendors.length; index++)
            Positioned(
              right: 28.0 + (index * 54) % 180,
              top: 42.0 + (index * 64) % 210,
              child: Tooltip(
                message: vendors[index].name,
                child: const Icon(Icons.storefront_rounded,
                    color: AppColors.deepTeal, size: 34),
              ),
            ),
          for (var index = 0; index < recyclingCenters.length; index++)
            Positioned(
              left: 72.0 + (index * 102) % 220,
              bottom: 60.0 + (index * 42) % 120,
              child: Tooltip(
                message: recyclingCenters[index].name,
                child: const Icon(Icons.recycling_rounded,
                    color: AppColors.emerald, size: 34),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: PremiumCard(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Map layers: complaints, vendors, recycling centers.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.complaint});

  final WasteComplaint complaint;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${complaint.id}: ${complaint.status.label}',
      child: Icon(
        Icons.location_pin,
        color: _statusColor(complaint.status),
        size: 42,
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  const _MapGridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.45)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 46) {
      canvas.drawLine(Offset(x, 0), Offset(x + 68, size.height), paint);
    }
    for (var y = 20.0; y < size.height; y += 56) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 30), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.lifecycleFilter,
    required this.statusFilter,
    required this.categoryFilter,
    required this.onLifecycleChanged,
    required this.onStatusChanged,
    required this.onCategoryChanged,
  });

  final ComplaintDashboardFilter lifecycleFilter;
  final ComplaintStatus? statusFilter;
  final ComplaintCategory? categoryFilter;
  final ValueChanged<ComplaintDashboardFilter> onLifecycleChanged;
  final ValueChanged<ComplaintStatus?> onStatusChanged;
  final ValueChanged<ComplaintCategory?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.filter,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          SegmentedButton<ComplaintDashboardFilter>(
            segments: [
              for (final filter in ComplaintDashboardFilter.values)
                ButtonSegment(value: filter, label: Text(filter.label)),
            ],
            selected: {lifecycleFilter},
            onSelectionChanged: (value) => onLifecycleChanged(value.first),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All status'),
                selected: statusFilter == null,
                onSelected: (_) => onStatusChanged(null),
              ),
              for (final status in ComplaintStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: statusFilter == status,
                  onSelected: (_) => onStatusChanged(status),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All category'),
                selected: categoryFilter == null,
                onSelected: (_) => onCategoryChanged(null),
              ),
              for (final category in ComplaintCategory.values.take(5))
                ChoiceChip(
                  label: Text(category.label),
                  selected: categoryFilter == category,
                  onSelected: (_) => onCategoryChanged(category),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComplaintListTile extends StatelessWidget {
  const _ComplaintListTile({required this.complaint});

  final WasteComplaint complaint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PremiumCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    complaint.id,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ),
                StatusChip(
                  label: complaint.status.label,
                  color: _statusColor(complaint.status),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(complaint.description),
            const SizedBox(height: 10),
            Text(
              '${complaint.category.label} â€¢ ${complaint.ward} â€¢ ${complaint.location.label}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

bool get _supportsGoogleMaps {
  if (!AppConfig.googleMapsEnabled) {
    return false;
  }
  if (kIsWeb) {
    return true;
  }
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

double _statusHue(ComplaintStatus status) {
  switch (status) {
    case ComplaintStatus.submitted:
    case ComplaintStatus.assigned:
      return BitmapDescriptor.hueRed;
    case ComplaintStatus.inProgress:
      return BitmapDescriptor.hueOrange;
    case ComplaintStatus.resolved:
      return BitmapDescriptor.hueGreen;
  }
}

Color _statusColor(ComplaintStatus status) {
  switch (status) {
    case ComplaintStatus.submitted:
    case ComplaintStatus.assigned:
      return AppColors.danger;
    case ComplaintStatus.inProgress:
      return AppColors.warning;
    case ComplaintStatus.resolved:
      return AppColors.emerald;
  }
}
