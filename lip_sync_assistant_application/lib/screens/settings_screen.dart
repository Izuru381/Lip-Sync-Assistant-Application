
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _fpsPreferenceKey = 'default_fps';

  int _fps = 24;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedFps = preferences.getInt(_fpsPreferenceKey) ?? 24;

      if (!mounted) return;

      setState(() {
        _fps = savedFps == 30 ? 30 : 24;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load settings: $error'),
        ),
      );
    }
  }

  Future<void> _saveFps(int value) async {
    final previousFps = _fps;

    setState(() {
      _fps = value;
      _isSaving = true;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setInt(_fpsPreferenceKey, value);

      if (!mounted) return;

      if (!saved) {
        throw Exception('The preference could not be saved.');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Default frame rate set to $value FPS.'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _fps = previousFps;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save frame rate: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Recording Preferences',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(
                color: Color(0xFFF0E8E7),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.video_settings_outlined,
                        color: Color(0xFFE65345),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Default Frame Rate',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose the default frame rate for new recording '
                    'sessions. You can still change it before recording.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _fps,
                      decoration: const InputDecoration(
                        labelText: 'Frame Rate',
                        border: OutlineInputBorder(),
                      ),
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
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                _saveFps(value);
                              }
                            },
                    ),
                  if (_isSaving) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 4),
                    Text(
                      'Saving preference...',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'About',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(
                color: Color(0xFFF0E8E7),
              ),
            ),
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(
                    Icons.graphic_eq,
                    color: Color(0xFFE65345),
                  ),
                  title: Text('Lip Sync Assistant'),
                  subtitle: Text('Create and preview lip-sync animations.'),
                ),
                const Divider(height: 1),
                ExpansionTile(
                  leading: const Icon(Icons.analytics_outlined),
                  title: const Text('Analysis Method'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Text(
                        'The application currently uses amplitude-based '
                        'analysis. It examines recorded audio levels and '
                        'assigns estimated mouth shapes to timed segments. '
                        'These segments are used for the mouth preview '
                        'and lip-sync timeline.',
                      ),
                    ),
                  ],
                ),
                const Divider(height: 1),
                ExpansionTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Analysis Limitations'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Text(
                        'Amplitude-based analysis estimates mouth movement '
                        'from audio volume. It does not recognize actual '
                        'phonemes or determine the speaker’s exact mouth '
                        'shape. The current implementation only assigns '
                        'Rest, U, O, and A/I based on amplitude levels. '
                        'It cannot reliably distinguish sounds that require '
                        'different mouth shapes, such as E, M/B/P, F/V, '
                        'L, or W/Q. Background noise may also affect '
                        'the estimates. The generated track should be '
                        'treated as an approximation.',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Lip Sync Assistant • Version 1.0.0',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
