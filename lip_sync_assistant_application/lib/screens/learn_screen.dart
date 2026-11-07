
import 'package:flutter/material.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Learn about phonemes, visemes, mouth shapes, '
            'and lip-sync timing here.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
