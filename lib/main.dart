// main.dart
import 'package:flutter/material.dart';
import 'menu_screen.dart';

void main() {
  runApp(const TankGameApp());
}

class TankGameApp extends StatelessWidget {
  const TankGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tank 1990',
      theme: ThemeData.dark(),
      home: const MenuScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

