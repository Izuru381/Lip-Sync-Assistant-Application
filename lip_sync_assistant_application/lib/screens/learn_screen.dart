import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/viseme_data.dart';

class LearnScreen extends StatefulWidget {
  final bool isActive;

  const LearnScreen({
    super.key,
    required this.isActive,
  });

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  int selectedIndex = 0;

  late final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  bool isPlaying = false;

  @override
  void initState() {
    super.initState();

    _audioPlayer = AudioPlayer();

    _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          isPlaying =
              state.playing &&
              state.processingState != ProcessingState.completed;
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant LearnScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isActive && !widget.isActive) {
      unawaited(_stopAudio());
    }
  }

  Future<void> _playAudio() async {
    final audioPath = visemes[selectedIndex].audioPath;

    if (audioPath == null) return;

    try {
      await _audioPlayer.stop();
      await _audioPlayer.setAsset(audioPath);
      await _audioPlayer.play();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to play audio: $e')));
    }
  }

  Future<void> _stopAudio() async {
    await _audioPlayer.stop();
  }

  Future<void> _selectViseme(int index) async {
    await _stopAudio();

    if (!mounted) return;

    setState(() {
      selectedIndex = index;
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedViseme = visemes[selectedIndex];
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explore Mouth Shapes',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap a mouth shape to learn how it is used in lip-sync '
              'animation.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),

            // Interactive mouth-shape chart
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visemes.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              itemBuilder: (context, index) {
                final viseme = visemes[index];
                final isSelected = selectedIndex == index;

                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _selectViseme(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                         ? const Color(0xFFFCE9E6)
                         : colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                           ? const Color(0xFFE65345)
                           : const Color(0xFFF0E8E7),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Image.asset(
                            viseme.imagePath,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.image_not_supported_outlined,
                                size: 36,
                                color: colorScheme.onSurfaceVariant,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          viseme.name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? const Color(0xFF3D2927)
                                    : colorScheme.onSurface,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 28),

            // Selected mouth-shape information
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Card(
                key: ValueKey(selectedIndex),
                elevation: 0,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: SizedBox(
                          height: 140,
                          child: Image.asset(
                            selectedViseme.imagePath,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.image_not_supported_outlined,
                                size: 48,
                                color: colorScheme.onSurfaceVariant,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        selectedViseme.name,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        selectedViseme.description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),

                      Text(
                        'Example words',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: selectedViseme.exampleWords.map((word) {
                                return Chip(
                                  label: Text(word),
                                  backgroundColor:
                                      const Color(0xFFFCE9E6),
                                  side: BorderSide.none,
                                );
                              }).toList(),
                            ),
                          ),

                          if (selectedViseme.audioPath != null) ...[
                            const SizedBox(width: 8),
                            SizedBox.square(
                              dimension: 44,
                              child: IconButton.filled(
                                tooltip: isPlaying
                                    ? 'Stop audio'
                                    : 'Play audio',
                                onPressed: isPlaying ? _stopAudio : _playAudio,
                                icon: Icon(
                                  isPlaying ? Icons.stop : Icons.play_arrow,
                                  size: 24,
                                ),
                                style: IconButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),

                      if (selectedViseme.audioPath == null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'No audio sample available for this mouth shape.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
