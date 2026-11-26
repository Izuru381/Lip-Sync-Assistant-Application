import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/session.dart';

Future<File> _getSessionsFile() async {
  final directory = await getApplicationDocumentsDirectory();

  return File('${directory.path}/lip_sync_sessions.json');
}

Future<List<Session>> loadSessions() async {
  final file = await _getSessionsFile();

  if (!await file.exists()) {
    return [];
  }

  final contents = await file.readAsString();

  if (contents.trim().isEmpty) {
    return [];
  }

  final decoded = jsonDecode(contents);

  if (decoded is! List) {
    throw const FormatException(
      'Saved sessions data is not in the expected format.',
    );
  }

  return decoded.map((item) {
    if (item is! Map) {
      throw const FormatException(
        'A saved session entry is invalid.',
      );
    }

    return Session.fromJson(
      Map<String, dynamic>.from(item),
    );
  }).toList();
}

Future<void> _writeSessions(List<Session> sessions) async {
  final file = await _getSessionsFile();

  final encoded = jsonEncode(
    sessions.map((item) => item.toJson()).toList(),
  );

  final temporaryFile = File('${file.path}.tmp');

  try {
    await temporaryFile.writeAsString(
      encoded,
      flush: true,
    );

    // Replace the previous session data with the completed file.
    await temporaryFile.rename(file.path);
  } catch (_) {
    // Clean up an incomplete temporary file if writing fails.
    if (await temporaryFile.exists()) {
      await temporaryFile.delete();
    }

    rethrow;
  }
}

Future<void> saveSession(Session session) async {
  if (session.id.trim().isEmpty) {
    throw ArgumentError('Session ID cannot be empty.');
  }
  
  if (session.audioPath.isEmpty) {
    throw ArgumentError('Session audio path cannot be empty.');
  }

  final audioFile = File(session.audioPath);

  if (!await audioFile.exists()) {
    throw FileSystemException(
      'The recorded audio file could not be found.',
      session.audioPath,
    );
  }

  if (await audioFile.length() == 0) {
    throw FileSystemException(
      'The recorded audio file is empty.',
      session.audioPath,
    );
  }

  final sessions = await loadSessions();

  final existingIndex = sessions.indexWhere(
    (item) => item.id == session.id,
  );

  if (existingIndex >= 0) {
    // Update the existing session without changing its position.
    sessions[existingIndex] = session;
  } else {
    // Add new sessions to the beginning of the list.
    sessions.insert(0, session);
  }

  await _writeSessions(sessions);
}

Future<void> deleteSession(String id) async {
  final sessions = await loadSessions();

  final matchingSessions = sessions.where(
    (session) => session.id == id,
  ).toList();

  if (matchingSessions.isNotEmpty) {
    final session = matchingSessions.first;
    final audioPath = session.audioPath;

    if (audioPath.isNotEmpty) {
      // Check whether another session uses the same audio file.
      final isUsedByAnotherSession = sessions.any(
        (otherSession) =>
            otherSession.id != id &&
            otherSession.audioPath.isNotEmpty &&
            File(otherSession.audioPath).absolute.path ==
                File(audioPath).absolute.path,
      );

      if (!isUsedByAnotherSession) {
        final directory = await getApplicationDocumentsDirectory();
        final audioFile = File(audioPath);

        // Only delete recordings created directly inside
        // the application's documents directory.
        final isAppRecording =
            audioFile.absolute.parent.path ==
                Directory(directory.path).absolute.path &&
            audioFile.uri.pathSegments.last.startsWith('recording_') &&
            audioFile.path.endsWith('.wav');

        if (isAppRecording && await audioFile.exists()) {
          await audioFile.delete();
        }
      }
    }
  }

  // Remove the session metadata.
  sessions.removeWhere((session) => session.id == id);

  await _writeSessions(sessions);
}