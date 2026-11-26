
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class AudioService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  bool _isRecording = false;
  String? _loadedPath;

  bool get isRecording => _isRecording;
  bool get isPlaying => _player.playing;
  Duration? get duration => _player.duration;

  Stream<PlayerState> get playerStateStream =>
      _player.playerStateStream;

  Stream<Duration> get positionStream =>
      _player.positionStream;

  Stream<Duration?> get durationStream =>
      _player.durationStream;

  Stream<Amplitude> get amplitudeStream =>
      _recorder.onAmplitudeChanged(
        const Duration(milliseconds: 100),
      );

  Future<void> startRecording() async {
    if (_isRecording) {
      throw StateError('A recording is already in progress.');
    }

    await _player.stop();
    _loadedPath = null;

    final hasPermission = await _recorder.hasPermission();

    if (!hasPermission) {
      throw Exception(
        'Microphone access was denied. '
        'Please allow microphone access in your browser settings.',
      );
    }

    String outputPath;

    if (kIsWeb) {
      outputPath = '';
    } else {
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      outputPath = '${directory.path}/recording_$timestamp.wav';
    }

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
      ),
      path: outputPath,
    );

    _isRecording = true;
  }

  Future<String?> stopRecording() async {
    if (!_isRecording) {
      return null;
    }

    try {
      return await _recorder.stop();
    } finally {
      _isRecording = false;
    }
  }

  Future<Duration?> loadRecording(String path) async {
    if (path.isEmpty) {
      throw Exception('No recorded audio is available to load.');
    }
  
    if (_loadedPath != path) {
      if (kIsWeb) {
        await _player.setUrl(path);
      } else {
        await _player.setFilePath(path);
      }
    
      _loadedPath = path;
    }
  
    return _player.duration;
  }

  Future<void> playRecording(String path) async {
   await loadRecording(path);

   final currentPosition = _player.position;
   final totalDuration = _player.duration;

   // Reset the player if playback has completed
   // or the playhead has reached the end.
   if (_player.processingState == ProcessingState.completed ||
       (totalDuration != null &&
           currentPosition >= totalDuration)) {
     await stopPlayback();
   }

   // Start playback without waiting for the entire
   // audio file to finish.
   unawaited(_player.play());
  }

  Future<void> stopPlayback() async {
    // Pause first, then return the playhead to the beginning.
    // Keeping the audio source loaded makes replay more predictable.
    await _player.pause();
    await _player.seek(Duration.zero);
  }

  Future<void> pausePlayback() async {
    await _player.pause();
  }

  Future<void> seekTo(Duration position) async {
    // A completed player must be reset before seeking to a
    // new position so it can play again normally.
    if (_player.processingState == ProcessingState.completed) {
      await _player.pause();
      await _player.seek(Duration.zero);
    }
  
    await _player.seek(position);
  }

  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}
