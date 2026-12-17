
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/audio_service.dart';
import '../models/session.dart';
import '../services/session_storage_service.dart';

class _AmplitudeSample {
  final double timeSeconds;
  final double decibels;

  const _AmplitudeSample({
    required this.timeSeconds,
    required this.decibels,
  });
}

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final AudioService _audioService = AudioService();
  final Stopwatch _stopwatch = Stopwatch();

  Timer? _timer;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  StreamSubscription<Amplitude>? _amplitudeSubscription;

  StreamSubscription<Duration>? _positionSubscription;

  final List<_AmplitudeSample> _amplitudeSamples = [];

  List<Map<String, dynamic>> _lipSyncSegments = [];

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

  bool _isRecording = false;
  bool _isProcessing = false;
  bool _isPlaying = false;

  int _fps = 24;
  bool _isLoadingDefaultFps = true;

  double _playbackPositionSeconds = 0;
  double _recordingDurationSeconds = 0;

  String? _recordedPath;
  String? _errorMessage;

  
  @override
  void initState() {
    super.initState();
    _loadDefaultFps();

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
  }

  Future<void> _loadDefaultFps() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedFps = preferences.getInt('default_fps') ?? 24;

      if (!mounted) return;

      setState(() {
        _fps = savedFps == 30 ? 30 : 24;
        _isLoadingDefaultFps = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _fps = 24;
        _isLoadingDefaultFps = false;
      });

      debugPrint('Could not load default FPS: $error');
    }
  }

  String get _formattedDuration {
    final duration = Duration(
      milliseconds: _isRecording
          ? _stopwatch.elapsedMilliseconds
          : (_recordingDurationSeconds * 1000).round(),
    );

    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  Future<void> _startRecording() async {
    if (_isRecording || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _recordedPath = null;
      _isPlaying = false;
    });

    try {
      await _audioService.startRecording();

      if (!mounted) {
        await _audioService.stopRecording();
        return;
      }

      _stopwatch
        ..reset()
        ..start();

      _playbackPositionSeconds = 0;
      _recordingDurationSeconds = 0;

        setState(() {
        _isRecording = true;
        });

        _amplitudeSamples.clear();
        _lipSyncSegments.clear();

        await _amplitudeSubscription?.cancel();

        _amplitudeSubscription = _audioService.amplitudeStream.listen(
        (amplitude) {
        if (!mounted || !_isRecording) return;

        _amplitudeSamples.add(
        _AmplitudeSample(
            timeSeconds: _stopwatch.elapsedMilliseconds / 1000.0,
            decibels: amplitude.current,
          ),
        );
      },
    );


      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (mounted && _isRecording) {
            setState(() {});
          }
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.toString().replaceFirst(
                'Exception: ',
                '',
              );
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

  Future<void> _stopRecording() async {
    if (!_isRecording || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    _timer?.cancel();
    _timer = null;
    _stopwatch.stop();
    _recordingDurationSeconds =
      _stopwatch.elapsedMilliseconds / 1000.0;

    try {
      final path = await _audioService.stopRecording();
      
      await _amplitudeSubscription?.cancel();
      _amplitudeSubscription = null;
      
      if (path != null && path.isNotEmpty) {
        try {
          final actualDuration =
              await _audioService.loadRecording(path);
      
          if (actualDuration != null &&
              actualDuration.inMilliseconds > 0) {
            _recordingDurationSeconds =
                actualDuration.inMilliseconds / 1000.0;
          }
        } catch (error) {
          debugPrint('Could not read audio duration: $error');
        }
      }
      
      _generateLipSyncTrack();

      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _recordedPath = path;
      });

      if (path == null || path.isEmpty) {
        setState(() {
          _errorMessage =
              'Recording stopped, but no audio output was returned.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _errorMessage = 'Could not stop recording: $error';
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

  Future<void> _saveSession() async {
    final path = _recordedPath;

    if (path == null || path.isEmpty || _isProcessing) return;

    final nameController = TextEditingController();

    final sessionName = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Save Session'),
          content: TextField(
            controller: nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Session Name',
              hintText: 'e.g. Character Dialogue',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();

                if (name.isNotEmpty) {
                  Navigator.pop(context, name);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    nameController.dispose();

    if (sessionName == null || sessionName.trim().isEmpty) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final session = Session(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: sessionName.trim(),
        audioPath: path,
        duration: _formattedDuration,
        durationSeconds: _recordingDurationSeconds,
        fps: _fps,
        analysisMethod: 'Amplitude-based',
        mouthTrack: List<Map<String, dynamic>>.from(
          _lipSyncSegments,
        ),
        date: DateTime.now().toString(),
      );

      final storageService = SessionStorageService();

      await storageService.saveSession(session);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session saved successfully!'),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Failed to save session: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _togglePlayback() async {
    final path = _recordedPath;

    if (path == null || path.isEmpty || _isProcessing) return;

    setState(() {
      _errorMessage = null;
      _isProcessing = true;
    });

    try {
      if (_isPlaying) {
        await _audioService.pausePlayback();
      } else {
        await _audioService.playRecording(path);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not play the recording: $error';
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
        _isPlaying = false;
        _playbackPositionSeconds = 0;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not stop playback: $error';
      });
    }
  }

  Future<void> _recordAgain() async {
    if (_isProcessing || _isRecording) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      await _audioService.stopPlayback();

      if (!mounted) return;

      _stopwatch
        ..stop()
        ..reset();

      setState(() {
        _recordedPath = null;
        _isPlaying = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not reset the recording: $error';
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

  
  void _generateLipSyncTrack() {
    if (_amplitudeSamples.isEmpty) {
      _lipSyncSegments = [];
      return;
    }
  
    final maxDecibels = _amplitudeSamples
        .map((sample) => sample.decibels)
        .reduce((a, b) => a > b ? a : b);
  
    // If the recording is extremely quiet, avoid classifying
    // background noise as speech.
    final threshold = maxDecibels < -55
        ? -35.0
        : maxDecibels - 18.0;
  
    final segments = <Map<String, dynamic>>[];
  
    String shapeFor(double decibels) {
      if (decibels < threshold) {
        return 'Rest';
      }
    
      if (decibels < threshold + 4) {
        return 'U';
      }
    
      if (decibels < threshold + 8) {
        return 'O';
      }
    
      return 'A/I';
    }
  
    for (final sample in _amplitudeSamples) {
      final shape = shapeFor(sample.decibels);
  
      if (segments.isNotEmpty &&
          segments.last['shape'] == shape) {
        segments.last['end'] = sample.timeSeconds;
      } else {
        segments.add({
          'start': sample.timeSeconds,
          'end': sample.timeSeconds,
          'shape': shape,
        });
      }
    }
  
    // Extend the final segment to the end of the recording.
    // This fills the remaining timeline visually; it does not
    // detect the actual mouth shape during that final interval.
    if (segments.isNotEmpty &&
        _recordingDurationSeconds > 0) {
      segments.last['end'] = _recordingDurationSeconds;
    }
  
    _lipSyncSegments = segments;
  }

  String get _currentViseme {
    if (_lipSyncSegments.isEmpty) {
      return 'Rest';
    }

    for (final segment in _lipSyncSegments) {
      final start = segment['start'] as double;
      final end = segment['end'] as double;

      if (_playbackPositionSeconds >= start &&
          _playbackPositionSeconds <= end) {
        return segment['shape'] as String;
      }
    }

    return 'Rest';
  }

  Widget _buildMouthPreview() {
    final viseme = _currentViseme;
    final imagePath = _visemeAssets[viseme]!;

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
                color: Color(0xFF6750A4),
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


    Widget _timelineLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    _playerStateSubscription?.cancel();
    _amplitudeSubscription?.cancel();
    _positionSubscription?.cancel();
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Session'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isRecording ? Icons.mic : Icons.mic_none,
                  size: 72,
                  color: _isRecording
                      ? Colors.red
                      : const Color(0xFF6750A4),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Record Your Dialogue',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  _isRecording
                      ? 'Recording in progress'
                      : _recordedPath != null
                          ? 'Recording completed'
                          : 'Record a voice clip to begin your lip-sync '
                              'animation.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Frame Rate',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        DropdownButton<int>(
                          value: _fps,
                          items: const [
                            DropdownMenuItem(
                              value: 24,
                              child: Text('24 FPS'),
                            ),
                            DropdownMenuItem(
                              value: 30,
                              child: Text('30 FPS'),
                            ),
                          ],
                          onChanged:_isLoadingDefaultFps || _isRecording || _isProcessing
                              ? null
                              : (value) {
                                  if (value == null) return;

                                  setState(() {
                                    _fps = value;
                                  });
                                },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _formattedDuration,
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _isLoadingDefaultFps || _isProcessing
                        ? null
                        : _isRecording
                            ? _stopRecording
                            : _recordedPath == null
                                ? _startRecording
                                : null,
                    icon: Icon(
                      _isRecording
                          ? Icons.stop
                          : Icons.fiber_manual_record,
                    ),
                    label: Text(
                      _isLoadingDefaultFps
                          ? 'Loading Settings...'
                          : _isProcessing
                              ? 'Please wait...'
                              : _isRecording
                                  ? 'Stop Recording'
                                  : _recordedPath != null
                                      ? 'Recording Complete'
                                      : 'Start Recording',
                    ),
                  ),
                ),
                if (_isRecording) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Speak clearly into your microphone.',
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_recordedPath != null) ...[
                  const SizedBox(height: 20),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Audio captured successfully.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing ? null : _togglePlayback,
                      icon: Icon(
                        _isPlaying ? Icons.pause : Icons.play_arrow,
                      ),
                      label: Text(
                        _isPlaying ? 'Pause Playback' : 'Play Recording',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing ? null : _stopPlayback,
                      icon: const Icon(Icons.stop),
                      label: const Text('Stop Playback'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: TextButton.icon(
                      onPressed: _isProcessing ? null : _recordAgain,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Discard and Record Again'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _isProcessing ? null : _saveSession,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Session'),
                    ),
                  ),
                ],
                if (_recordedPath != null) ...[
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Audio Analysis',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Samples collected: ${_amplitudeSamples.length}',
                        ),
                        Text(
                          'Timed segments: ${_lipSyncSegments.length}',
                        ),
                        const SizedBox(height: 12),
                        if (_lipSyncSegments.isEmpty)
                          const Text(
                            'No usable amplitude samples were collected. '
                            'Try recording again.',
                          )
                        else
                          ..._lipSyncSegments.take(12).map((segment) {
                            final startSeconds = segment['start'] as double;
                            final endSeconds = segment['end'] as double;
                            
                            final start = startSeconds.toStringAsFixed(2);
                            final end = endSeconds.toStringAsFixed(2);
                            
                            final startFrame = (startSeconds * _fps).floor();
                            final endFrame = (endSeconds * _fps).floor();
              
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.graphic_eq),
                              title: Text(segment['shape'] as String),
                              subtitle: Text(
                              '$start s – $end s\n'
                              'Frames $startFrame – $endFrame ($_fps FPS)',
                            ),
                            );
                          }),
                        if (_lipSyncSegments.length > 12)
                          Text(
                            'Showing 12 of ${_lipSyncSegments.length} segments.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              
              if (_recordedPath != null) ...[
                const SizedBox(height: 20),
                _buildMouthPreview(),
              ],

                if (_recordedPath != null &&
                    _recordingDurationSeconds > 0) ...[
                  const SizedBox(height: 20),
                  Card(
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
                            'Position: '
                            '${_playbackPositionSeconds.toStringAsFixed(2)} s',
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Current Frame: '
                            '${(_playbackPositionSeconds * _fps).floor()} '
                            '($_fps FPS)',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final duration = _recordingDurationSeconds;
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
                                    for (final segment in _lipSyncSegments)
                                      Positioned(
                                        left: ((segment['start'] as double) /
                                                duration *
                                                width)
                                            .clamp(0.0, width),
                                        width: (((segment['end'] as double) -
                                                        (segment['start'] as double))
                                                    .clamp(0.02, duration) /
                                                duration *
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
                                              'U' => Colors.blue.shade300,
                                              'O' => Colors.orange.shade300,
                                              'A/I' => Colors.purple.shade300,
                                              _ => Colors.grey.shade400,
                                            },
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      left: (_playbackPositionSeconds /
                                              duration *
                                              width)
                                          .clamp(0.0, width - 2),
                                      top: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 2,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              _timelineLegend(Colors.grey.shade400, 'Rest'),
                              _timelineLegend(Colors.blue.shade300, 'U'),
                              _timelineLegend(Colors.orange.shade300, 'O'),
                              _timelineLegend(Colors.purple.shade300, 'A/I'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Slider(
                            min: 0,
                            max: _recordingDurationSeconds,
                            value: _playbackPositionSeconds
                                .clamp(0.0, _recordingDurationSeconds),
                          
                            // Pause as soon as the user starts moving the slider.
                            onChangeStart: (_) async {
                              if (_isPlaying) {
                                await _audioService.pausePlayback();
                              }
                            },
                          
                            // Move the playhead without automatically restarting playback.
                            onChanged: (value) {
                              setState(() {
                                _playbackPositionSeconds = value;
                              });
                          
                              unawaited(
                                _audioService.seekTo(
                                  Duration(
                                    milliseconds: (value * 1000).round(),
                                  ),
                                ),
                              );
                            },
                          
                            // Make sure the final selected position is applied.
                            onChangeEnd: (value) {
                              unawaited(
                                _audioService.seekTo(
                                  Duration(
                                    milliseconds: (value * 1000).round(),
                                  ),
                                ),
                              );
                            },
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_playbackPositionSeconds.toStringAsFixed(2)} s',
                              ),
                              Text(
                                '${_recordingDurationSeconds.toStringAsFixed(2)} s',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 20),
                  Container(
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
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
