
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const LipSyncAssistantApp());
}

class LipSyncAssistantApp extends StatelessWidget {
  const LipSyncAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    const coral = Color(0xFFE65345);

    return MaterialApp(
      title: 'Lip Sync Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: coral,
          brightness: Brightness.light,
        ).copyWith(
          primary: coral,
          onPrimary: Colors.white,
          secondary: const Color(0xFFF2A69B),
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F7F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F7F7),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
