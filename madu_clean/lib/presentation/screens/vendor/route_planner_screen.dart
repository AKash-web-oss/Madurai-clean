import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class RoutePlannerScreen extends StatelessWidget {
  const RoutePlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final pendingStops =
            state.collectionStops.where((stop) => !stop.collected).toList();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PremiumCard(
              child: Row(
                children: [
                  const Icon(Icons.alt_route_rounded,
                      color: AppColors.deepTeal, size: 34),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Optimized route',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        Text(
                            '${pendingStops.length} pending stops • ${_pendingKg(pendingStops).toStringAsFixed(0)} kg'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 300,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: _supportsGoogleMaps
                    ? _GoogleRouteMap(stops: pendingStops)
                    : _FallbackRouteMap(stops: pendingStops),
              ),
            ),
            const SizedBox(height: 18),
            for (var index = 0; index < state.collectionStops.length; index++)
              _StopCard(index: index + 1, stop: state.collectionStops[index]),
          ],
        );
      },
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({required this.index, required this.stop});

  final int index;
  final CollectionStop stop;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(child: Text('$index')),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stop.area,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      Text(
                          '${stop.wasteType.label} • ${stop.quantityKg.toStringAsFixed(0)} kg • ${stop.pickupWindow}'),
                    ],
                  ),
                ),
                StatusChip(
                  label: stop.collected ? 'Collected' : 'Pending',
                  color: stop.collected ? AppColors.emerald : AppColors.saffron,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: stop.collected
                        ? null
                        : () => state.markCollected(stop.listingId),
                    icon: const Icon(Icons.done_all_rounded),
                    label: Text(AppLocalizations.of(context).markCollected),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'Navigate',
                  onPressed: () => _openNavigation(stop.location),
                  icon: const Icon(Icons.navigation_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openNavigation(MaduraiLocation location) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${location.latitude},${location.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _GoogleRouteMap extends StatelessWidget {
  const _GoogleRouteMap({required this.stops});

  final List<CollectionStop> stops;

  @override
  Widget build(BuildContext context) {
    final points = stops
        .map((stop) => LatLng(stop.location.latitude, stop.location.longitude))
        .toList(growable: false);
    return GoogleMap(
      initialCameraPosition:
          const CameraPosition(target: LatLng(9.9252, 78.1198), zoom: 12.4),
      zoomControlsEnabled: false,
      markers: {
        for (var index = 0; index < stops.length; index++)
          Marker(
            markerId: MarkerId(stops[index].listingId),
            position: LatLng(stops[index].location.latitude,
                stops[index].location.longitude),
            infoWindow: InfoWindow(
                title: 'Stop ${index + 1}', snippet: stops[index].area),
          ),
      },
      polylines: {
        if (points.length > 1)
          Polyline(
            polylineId: const PolylineId('optimized-route'),
            color: AppColors.deepTeal,
            width: 5,
            points: points,
          ),
      },
    );
  }
}

class _FallbackRouteMap extends StatelessWidget {
  const _FallbackRouteMap({required this.stops});

  final List<CollectionStop> stops;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.deepTeal.withOpacity(0.1)),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _RoutePainter()),
          ),
          for (var index = 0; index < stops.length; index++)
            Positioned(
              left: 36.0 + index * 78,
              top: 190.0 - index * 52,
              child: CircleAvatar(
                backgroundColor: AppColors.deepTeal,
                child: Text('${index + 1}',
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.deepTeal
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(48, size.height - 72)
      ..cubicTo(120, size.height - 120, 120, 80, size.width - 52, 72);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

double _pendingKg(List<CollectionStop> stops) {
  return stops.fold<double>(0, (sum, stop) => sum + stop.quantityKg);
}
