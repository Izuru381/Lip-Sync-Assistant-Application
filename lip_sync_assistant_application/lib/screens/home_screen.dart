
import 'package:flutter/material.dart';

import '../models/session.dart';
import '../widgets/session_card.dart';
import 'learn_screen.dart';
import 'record_screen.dart';
import 'settings_screen.dart';
import 'session_view_screen.dart';
import '../services/session_storage_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  List<Session> _sessions = [];

  bool _isLoadingSessions = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      final storageService = SessionStorageService();
      final loadedSessions = await storageService.loadSessions();

      if (!mounted) return;

      setState(() {
        _sessions = loadedSessions;
        _isLoadingSessions = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingSessions = false;
        _loadError = 'Failed to load sessions: $error';
      });
    }
  }

  Future<void> _openNewSession() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RecordScreen(),
      ),
    );

    if (!mounted) return;

    await _loadSessions();
  }

  Future<void> _onNavigationTapped(int index) async {
    if (index == 0) {
      setState(() {
        _selectedIndex = 0;
      });
      return;
    }
  
    setState(() {
      _selectedIndex = index;
    });
  
    if (index == 1) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const LearnScreen(),
        ),
      );
    } else if (index == 2) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const SettingsScreen(),
        ),
      );
    }
  
    if (!mounted) return;
  
    setState(() {
      _selectedIndex = 0;
    });
  }

  void _openSession(Session session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionViewScreen(
          session: session,
        ),
      ),
    );
  }


  
  Future<void> _deleteSession(Session session) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Session?'),
          content: Text(
            'Are you sure you want to delete '
            '"${session.name}"? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    // Stop if the page was closed or the user cancelled.
    if (!mounted || shouldDelete != true) return;

    // Get the messenger before performing more async operations.
    final messenger = ScaffoldMessenger.of(context);

    if (session.id.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Cannot delete a session without an ID.'),
        ),
      );
      return;
    }

    try {
      final storageService = SessionStorageService();

      await storageService.deleteSession(session.id);

      if (!mounted) return;

      await _loadSessions();

      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Session deleted successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to delete session: $error'),
        ),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.graphic_eq, size: 28),
            SizedBox(width: 10),
            Text(
              'Lip Sync Assistant',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Bring your dialogue to life.',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create, preview, and organize your lip-sync animations.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _openNewSession,
              icon: const Icon(Icons.add),
              label: const Text('New Session'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Projects',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_sessions.length} projects',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_isLoadingSessions)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_loadError != null)
              Column(
                children: [
                  Text(
                    _loadError!,
                    style: const TextStyle(
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _loadSessions,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              )
            else if (_sessions.isEmpty)
              _buildEmptyState()
            else
              ..._sessions.map(
                (session) => SessionCard(
                  session: session,
                  onTap: () => _openSession(session),
                  onDelete: () => _deleteSession(session),
                ),
              ),
            const SizedBox(height: 24),
            Card(
              elevation: 0,
              color: const Color(0xFFECE6FA),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 36,
                      color: Color(0xFF6750A4),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New to lip sync?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF34245F),
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Learn mouth shapes and animation timing.',
                            style: TextStyle(
                              color: Color(0xFF51466D),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LearnScreen(),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.arrow_forward,
                        color: Color(0xFF6750A4),
                      ),
                      tooltip: 'Open Learn',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onNavigationTapped,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(
              Icons.movie_creation_outlined,
              size: 48,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 12),
            const Text(
              'No projects yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Create a new session to get started.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
