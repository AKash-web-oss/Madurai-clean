import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';

class MapPinData {
  const MapPinData({
    required this.label,
    required this.color,
    required this.x,
    required this.y,
    this.latitude,
    this.longitude,
  });

  final String label;
  final Color color;
  final double x;
  final double y;
  final double? latitude;
  final double? longitude;
}

class OpsMapPreview extends StatelessWidget {
  const OpsMapPreview({
    super.key,
    required this.pins,
    this.showRoute = false,
    this.height = 280,
  });

  final List<MapPinData> pins;
  final bool showRoute;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (_supportsGoogleMaps &&
        pins.any((pin) => pin.latitude != null && pin.longitude != null)) {
      return SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(
                pins.firstWhere((pin) => pin.latitude != null).latitude!,
                pins.firstWhere((pin) => pin.longitude != null).longitude!,
              ),
              zoom: 13.2,
            ),
            zoomControlsEnabled: false,
            myLocationButtonEnabled: true,
            markers: {
              for (final pin in pins)
                if (pin.latitude != null && pin.longitude != null)
                  Marker(
                    markerId: MarkerId(pin.label),
                    position: LatLng(pin.latitude!, pin.longitude!),
                    infoWindow: InfoWindow(title: pin.label),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      _markerHue(pin.color),
                    ),
                  ),
            },
            polylines: showRoute
                ? {
                    Polyline(
                      polylineId: const PolylineId('ops_route'),
                      color: AppColors.navy,
                      width: 5,
                      points: [
                        for (final pin in pins)
                          if (pin.latitude != null && pin.longitude != null)
                            LatLng(pin.latitude!, pin.longitude!),
                      ],
                    ),
                  }
                : const {},
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondary.withOpacity(0.08),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MapGridPainter(
                    Theme.of(context).colorScheme.outlineVariant,
                    showRoute: showRoute,
                    pins: pins,
                  ),
                ),
              ),
              for (final pin in pins)
                Positioned(
                  left: pin.x,
                  top: pin.y,
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: pin.color,
                        child: Text(
                          pin.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Icon(Icons.location_on_rounded,
                          color: pin.color, size: 20),
                    ],
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.map_rounded,
                            color: AppColors.navy, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Map preview. Enable GOOGLE_MAPS_ENABLED with an API key for live Google Maps.',
                            style: TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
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

double _markerHue(Color color) {
  if (color == AppColors.emerald) {
    return BitmapDescriptor.hueGreen;
  }
  if (color == AppColors.saffron || color == AppColors.warning) {
    return BitmapDescriptor.hueOrange;
  }
  if (color == AppColors.danger) {
    return BitmapDescriptor.hueRed;
  }
  return BitmapDescriptor.hueAzure;
}

class _MapGridPainter extends CustomPainter {
  const _MapGridPainter(
    this.color, {
    required this.showRoute,
    required this.pins,
  });

  final Color color;
  final bool showRoute;
  final List<MapPinData> pins;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = color.withOpacity(0.45)
      ..strokeWidth = 1.1;
    for (var x = -40.0; x < size.width; x += 58) {
      canvas.drawLine(Offset(x, 0), Offset(x + 80, size.height), gridPaint);
    }
    for (var y = 24.0; y < size.height; y += 58) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 30), gridPaint);
    }

    if (!showRoute || pins.length < 2) {
      return;
    }
    final routePaint = Paint()
      ..color = AppColors.navy
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(pins.first.x + 20, pins.first.y + 20);
    for (final pin in pins.skip(1)) {
      path.lineTo(pin.x + 20, pin.y + 20);
    }
    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
