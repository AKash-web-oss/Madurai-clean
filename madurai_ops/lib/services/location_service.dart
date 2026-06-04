import 'package:geolocator/geolocator.dart';

class LocationService {
  const LocationService._();

  static Future<Position?> currentPositionIfAllowed() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }
}
