import 'package:flutter/material.dart';

void main() => runApp(const NavIqApp());

class NavIqApp extends StatelessWidget {
  const NavIqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NavIQ',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.navigation_rounded, size: 72),
            const SizedBox(height: 16),
            Text('NavIQ', style: text.headlineLarge),
            const SizedBox(height: 8),
            Text('পথে ঘুমান, গন্তব্যে জাগুন', style: text.titleMedium),
          ],
        ),
      ),
    );
  }
}
