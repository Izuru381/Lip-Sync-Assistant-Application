
class Session {
  final String id;
  final String name;
  final String audioPath;
  final String duration;
  final double durationSeconds;
  final int fps;
  final String analysisMethod;
  final List<Map<String, dynamic>> mouthTrack;
  final String date;

  const Session({
    required this.name,
    required this.duration,
    required this.fps,
    required this.date,
    this.id = '',
    this.audioPath = '',
    this.durationSeconds = 0,
    this.analysisMethod = 'Amplitude-based',
    this.mouthTrack = const [],
  });

  // Convert a session into JSON-compatible data.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'audioPath': audioPath,
      'duration': duration,
      'durationSeconds': durationSeconds,
      'fps': fps,
      'analysisMethod': analysisMethod,
      'mouthTrack': mouthTrack,
      'date': date,
    };
  }

  // Reconstruct a Session from saved JSON data.
  factory Session.fromJson(Map<String, dynamic> json) {
    final rawTrack = json['mouthTrack'] as List<dynamic>? ?? [];

    return Session(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Untitled Session',
      audioPath: json['audioPath']?.toString() ?? '',
      duration: json['duration']?.toString() ?? '00:00',
      durationSeconds:
          (json['durationSeconds'] as num?)?.toDouble() ?? 0.0,
      fps: (json['fps'] as num?)?.toInt() ?? 24,
      analysisMethod:
          json['analysisMethod']?.toString() ?? 'Amplitude-based',
      mouthTrack: rawTrack
          .map((segment) => Map<String, dynamic>.from(segment as Map))
          .toList(),
      date: json['date']?.toString() ?? '',
    );
  }
}
