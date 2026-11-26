
import '../models/session.dart';

// The web implementation does not currently provide
// persistent audio-file storage.

Future<List<Session>> loadSessions() async {
  return [];
}

Future<void> saveSession(Session session) async {
  throw UnsupportedError(
    'Persistent audio session saving is currently '
    'supported on Android and other native platforms.',
  );
}

Future<void> deleteSession(String id) async {
  throw UnsupportedError(
    'Persistent session deletion is currently '
    'supported on Android and other native platforms.',
  );
}
