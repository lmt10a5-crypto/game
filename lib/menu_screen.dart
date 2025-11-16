
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game_screen.dart';
import 'game_control.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int selectedOption = 0;
  int highScore = 0;

  @override
  void initState() {
    super.initState();
    _loadHighScore();
  }

  void _loadHighScore() async {
    final ctrl = GameControl();
    final hs = await ctrl.getHighScore();
    setState(() {
      highScore = hs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
                event.logicalKey == LogicalKeyboardKey.keyW) {
              setState(() {
                selectedOption = (selectedOption - 1) % 2;
                if (selectedOption < 0) selectedOption = 1;
              });
            } else if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
                event.logicalKey == LogicalKeyboardKey.keyS) {
              setState(() {
                selectedOption = (selectedOption + 1) % 2;
              });
            } else if (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space) {
              _startGame();
            }
          }
          return KeyEventResult.handled;
        },
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Show a logo/image from assets if available
              SizedBox(
                height: 120,
                child: Image.asset(
                  'assets/image/Người chơi 1.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'TANK 1990',
                style: TextStyle(
                  fontSize: 60,
                  fontWeight: FontWeight.bold,
                  color: Colors.yellow,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 80),
              _buildMenuItem('BẮT ĐẦU', 0),
              const SizedBox(height: 80),
              Text('High Score: $highScore', style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 10),
              const Text(
                'Player: WASD + SPACE',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'W/↑ hoặc ENTER để chọn',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(String text, int index) {
    bool isSelected = selectedOption == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedOption = index;
        });
        _startGame();
      },
      child: Container(
        width: 300,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? Colors.red : Colors.transparent,
          border: Border.all(
            color: isSelected ? Colors.yellow : Colors.white,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isSelected)
              const Icon(Icons.play_arrow, color: Colors.yellow, size: 24),
            const SizedBox(width: 10),
            Text(
              text,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.yellow : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startGame() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GameScreen(),
      ),
    );
    // reload high score when returning from game
    _loadHighScore();
  }
}
