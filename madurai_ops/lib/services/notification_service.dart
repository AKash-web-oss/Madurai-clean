import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  const NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initializeLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    try {
      await _plugin.initialize(settings);
    } catch (_) {
      // Local notifications are non-critical during first install/configuration.
    }
  }

  static Future<void> showDispatchAccepted(String complaintId) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'dispatch',
        'Dispatch updates',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    try {
      await _plugin.show(
        complaintId.hashCode,
        'Dispatch accepted',
        '$complaintId was accepted by the field worker.',
        details,
      );
    } catch (_) {}
  }
}
