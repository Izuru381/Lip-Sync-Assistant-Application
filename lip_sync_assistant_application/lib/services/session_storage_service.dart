
import '../models/session.dart';

import 'session_storage_service_stub.dart'
    if (dart.library.io) 'session_storage_service_io.dart' as platform;

class SessionStorageService {
  Future<List<Session>> loadSessions() {
    return platform.loadSessions();
  }

  Future<void> saveSession(Session session) {
    return platform.saveSession(session);
  }

  Future<void> deleteSession(String id) {
    return platform.deleteSession(id);
  }
}
