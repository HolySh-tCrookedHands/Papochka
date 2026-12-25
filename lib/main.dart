import 'package:flutter/material.dart';

import 'screens/role_selector_screen.dart';

void main() {
  runApp(const PapochkaApp());
}

class PapochkaApp extends StatelessWidget {
  const PapochkaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Papochka Coffee',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6F4E37), // Кофейный оттенок
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const RoleSelectorScreen(),
    );
  }
}
