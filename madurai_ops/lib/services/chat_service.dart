class ChatService {
  const ChatService._();

  static Future<void> sendAdminWorkerMessage({
    required String workerId,
    required String message,
  }) async {
    // Firestore /chats integration point. Kept as a side-effect free stub until
    // the shared Firebase project is configured.
  }
}
