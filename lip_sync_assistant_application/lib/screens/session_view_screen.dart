import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/session.dart';
import '../services/audio_service.dart';

class SessionViewScreen extends StatefulWidget {
  final Session session;

  const SessionViewScreen({
    super.key,
    required this.session,
  });

  @override
  State<SessionViewScreen> createState() => _SessionViewScreenState();
}

class _SessionViewScreenState extends State<SessionViewScreen> {
  final AudioService _audioService = AudioService();

  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;

  bool _isLoading = true;
  bool _isPlaying = false;
  bool _isProcessing = false;

  double _playbackPositionSeconds = 0;
  String? _errorMessage;

  final Map<String, String> _visemeAssets = {
    'Rest': 'assets/visemes/rest.png',
    'A/I': 'assets/visemes/ai.png',
    'E': 'assets/visemes/e.png',
    'O': 'assets/visemes/o.png',
    'U': 'assets/visemes/u.png',
    'M/B/P': 'assets/visemes/mbp.png',
    'F/V': 'assets/visemes/fv.png',
    'L': 'assets/visemes/l.png',
    'W/Q': 'assets/visemes/wq.png',
  };

  double get _duration => widget.session.durationSeconds;

  int get _currentFrame =>
      (_playbackPositionSeconds * widget.session.fps).floor();

  String get _currentViseme {
    final track = widget.session.mouthTrack;

    for (final segment in track) {
      final start = (segment['start'] as num).toDouble();
      final end = (segment['end'] as num).toDouble();

      if (_playbackPositionSeconds >= start &&
          _playbackPositionSeconds <= end) {
        return segment['shape']?.toString() ?? 'Rest';
      }
    }

    return 'Rest';
  }

  @override
  void initState() {
    super.initState();

    _playerStateSubscription =
        _audioService.playerStateStream.listen((state) {
      if (!mounted) return;

      setState(() {
        _isPlaying = state.playing;
      });

      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _isPlaying = false;
        });
      }
    });

    _positionSubscription =
        _audioService.positionStream.listen((position) {
      if (!mounted) return;

      setState(() {
        _playbackPositionSeconds =
            position.inMilliseconds / 1000.0;
      });
    });

    _loadSessionAudio();
  }

  Future<void> _loadSessionAudio() async {
    try {
      final path = widget.session.audioPath;

      if (path.isEmpty) {
        throw Exception('This session has no audio file path.');
      }

      await _audioService.loadRecording(path);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not load session audio: $error';
      });
    }
  }

  Future<void> _togglePlayback() async {
    if (_isProcessing || _isLoading) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      if (_isPlaying) {
        await _audioService.pausePlayback();
      } else {
        await _audioService.playRecording(
          widget.session.audioPath,
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not play audio: $error';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _stopPlayback() async {
    if (_isProcessing) return;

    try {
      await _audioService.stopPlayback();

      if (!mounted) return;

      setState(() {
        _playbackPositionSeconds = 0;
        _isPlaying = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not stop playback: $error';
      });
    }
  }

  Future<void> _seekTo(double value) async {
    setState(() {
      _playbackPositionSeconds = value;
    });

    try {
      await _audioService.seekTo(
        Duration(
          milliseconds: (value * 1000).round(),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not seek audio: $error';
      });
    }
  }

  Widget _buildMouthPreview() {
    final viseme = _currentViseme;
    final imagePath = _visemeAssets[viseme] ??
        _visemeAssets['Rest']!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Mouth Preview',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 220,
              height: 160,
              child: Image.asset(
                imagePath,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              viseme,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFFE65345),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Estimated mouth shape at current playback position',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline() {
    if (_duration <= 0) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lip-Sync Timeline',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Position: ${_playbackPositionSeconds.toStringAsFixed(2)} s',
            ),
            Text(
              'Current Frame: $_currentFrame '
              '(${widget.session.fps} FPS)',
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      for (final segment
                          in widget.session.mouthTrack)
                        Positioned(
                          left: (((segment['start'] as num)
                                      .toDouble() /
                                  _duration) *
                              width)
                              .clamp(0.0, width),
                          width: (((segment['end'] as num)
                                          .toDouble() -
                                      (segment['start'] as num)
                                          .toDouble()) /
                                  _duration *
                                  width)
                              .clamp(2.0, width),
                          top: 0,
                          bottom: 0,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 1,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: switch (segment['shape']) {
                                'Rest' => Colors.grey.shade400,
                                'U' => const Color(0xFFF2A69B),
                                'O' => const Color(0xFFF4B183),
                                'A/I' => const Color(0xFFE65345),
                                _ => Colors.grey.shade400,
                              },
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      Positioned(
                        left: (_playbackPositionSeconds /
                                _duration *
                                width)
                            .clamp(0.0, width - 2),
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: const Color(0xFFE65345),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Slider(
              min: 0,
              max: _duration,
              value: _playbackPositionSeconds
                  .clamp(0.0, _duration),
              onChanged: _isLoading
                  ? null
                  : (value) {
                      unawaited(_seekTo(value));
                    },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_playbackPositionSeconds.toStringAsFixed(2)} s',
                ),
                Text('${_duration.toStringAsFixed(2)} s'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    if (_errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _audioService.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.session.name),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    widget.session.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.session.duration} | '
                    '${widget.session.fps} FPS',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isProcessing
                              ? null
                              : _togglePlayback,
                          icon: Icon(
                            _isPlaying
                                ? Icons.pause
                                : Icons.play_arrow,
                          ),
                          label: Text(
                            _isPlaying ? 'Pause' : 'Play',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isProcessing
                              ? null
                              : _stopPlayback,
                          icon: const Icon(Icons.stop),
                          label: const Text('Stop'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildMouthPreview(),
                  const SizedBox(height: 20),
                  _buildTimeline(),
                  const SizedBox(height: 20),
                  _buildError(),
                ],
              ),
      ),
    );
  }
}