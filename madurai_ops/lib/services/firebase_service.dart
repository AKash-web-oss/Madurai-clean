import 'package:firebase_core/firebase_core.dart';

import '../core/config/app_config.dart';

class FirebaseService {
  const FirebaseService._();

  static Future<bool> initializeIfConfigured() async {
    if (!AppConfig.firebaseSyncEnabled) {
      return false;
    }
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
