import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../domain/entities/namma_models.dart';

class FirebaseGateway {
  FirebaseGateway({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseMessaging? messaging,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseMessaging _messaging;

  static Future<bool> initializeIfConfigured() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Stream<List<WasteComplaint>> watchComplaints() {
    return _firestore
        .collection('complaints')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WasteComplaint.fromMap({...doc.data(), 'id': doc.id}))
            .toList());
  }

  Future<void> submitComplaint(WasteComplaint complaint) {
    return _firestore
        .collection('complaints')
        .doc(complaint.id)
        .set(complaint.toMap(), SetOptions(merge: true));
  }

  Stream<List<WasteListing>> watchNearbyListings() {
    return _firestore
        .collection('wasteListings')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WasteListing.fromMap({...doc.data(), 'id': doc.id}))
            .toList());
  }

  Future<String> uploadPhotoBytes({
    required Uint8List bytes,
    required String path,
    required String contentType,
  }) async {
    final task = await _storage.ref(path).putData(
          bytes,
          SettableMetadata(contentType: contentType),
        );
    return task.ref.getDownloadURL();
  }

  Future<String?> requestMessagingToken() async {
    await _messaging.requestPermission();
    return _messaging.getToken();
  }
}
