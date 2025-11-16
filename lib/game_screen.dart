// lib/screens/game_screen.dart

import 'dart:async';
// ignore: unused_import
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// ignore: unused_import
import '/player_tank.dart';
// ignore: unused_import
import 'enemy_tank.dart';
// ignore: unused_import
import 'bullet.dart';
// ignore: unused_import
import 'game_map.dart';
// ignore: unused_import
import 'tank.dart';
import 'direction.dart';
// ignore: unused_import
import 'level_manager.dart';
import 'game_painter.dart';
import 'game_control.dart';
import 'sound_manager.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameControl gameControl;
  Timer? gameLoop;

  // images used by painter
  ui.Image? playerImage;
  ui.Image? brickImage;
  ui.Image? stoneImage;
  ui.Image? grassImage;
  ui.Image? waterImage;

  @override
  void initState() {
    super.initState();
    gameControl = GameControl();
    _initGame();
    _startGameLoop();
  }

  void _initGame() async {
    await gameControl.init();
    _loadAssets();
  }

  Future<ui.Image?> _loadImage(String asset) async {
    try {
      final data = await rootBundle.load(asset);
      final bytes = data.buffer.asUint8List();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (e) {
      return null;
    }
  }

  void _loadAssets() async {
    playerImage = await _loadImage('assets/image/Người chơi 1.png');
    brickImage = await _loadImage('assets/image/Tường gạch.png');
    stoneImage = await _loadImage('assets/image/Tường đá.png');
    grassImage = await _loadImage('assets/image/Khối cỏ.png');
    waterImage = await _loadImage('assets/image/Khối nước.png');
    setState(() {});
  }

  void _startGameLoop() {
    gameLoop = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (mounted) {
        setState(() {
          gameControl.update();
          // react to state transitions: show dialogs from UI
          if (gameControl.isLevelComplete) {
            _showLevelCompleteDialog();
          } else if (gameControl.isGameOver) {
            _showGameOverDialog();
          }
        });
      }
    });
  }

  // UI dialogs use gameControl's state (player, levelManager, etc.)
  void _showLevelCompleteDialog() {
    if (!mounted) return;
    gameLoop?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text(
          'HOÀN THÀNH LEVEL ${gameControl.levelManager.currentLevel}!',
          style: const TextStyle(
            color: Colors.yellow,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🎉 Thưởng: +${gameControl.levelManager.getLevelCompletionBonus()} điểm',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              'Điểm: ${gameControl.player.score}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              '💀 Tổng tiêu diệt: ${gameControl.levelManager.totalEnemiesDefeated}',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              gameControl.nextLevel();
              _startGameLoop();
            },
            style: TextButton.styleFrom(backgroundColor: Colors.green),
            child: const Text(
              'LEVEL TIẾP THEO',
              style: TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('MENU', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showGameOverDialog() {
    if (!mounted) return;
    gameLoop?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          'GAME OVER',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '📊 Đạt Level: ${gameControl.levelManager.currentLevel}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              '⭐ Điểm: ${gameControl.player.score}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              '💀 Tổng tiêu diệt: ${gameControl.levelManager.totalEnemiesDefeated}',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('MENU', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    gameLoop?.cancel();
    SoundManager().stopBgm();
    for (var enemy in gameControl.enemies) {
      enemy.dispose();
    }
    super.dispose();
  }

  // Helper for touch buttons: handle press and release
  void _onDirectionPress(Direction d) {
    gameControl.pressDirection(d);
  }

  void _onDirectionRelease(Direction d) {
    gameControl.releaseDirection(d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
            // Keyboard mapping: WASD and arrows
            final key = event.logicalKey;
            if (key == LogicalKeyboardKey.keyW ||
                key == LogicalKeyboardKey.arrowUp)
              _onDirectionPress(Direction.up);
            if (key == LogicalKeyboardKey.keyS ||
                key == LogicalKeyboardKey.arrowDown)
              _onDirectionPress(Direction.down);
            if (key == LogicalKeyboardKey.keyA ||
                key == LogicalKeyboardKey.arrowLeft)
              _onDirectionPress(Direction.left);
            if (key == LogicalKeyboardKey.keyD ||
                key == LogicalKeyboardKey.arrowRight)
              _onDirectionPress(Direction.right);

            if (event.logicalKey == LogicalKeyboardKey.space &&
                gameControl.player.isAlive) {
              gameControl.shoot();
            }
          } else if (event is KeyUpEvent) {
            final key = event.logicalKey;
            if (key == LogicalKeyboardKey.keyW ||
                key == LogicalKeyboardKey.arrowUp)
              _onDirectionRelease(Direction.up);
            if (key == LogicalKeyboardKey.keyS ||
                key == LogicalKeyboardKey.arrowDown)
              _onDirectionRelease(Direction.down);
            if (key == LogicalKeyboardKey.keyA ||
                key == LogicalKeyboardKey.arrowLeft)
              _onDirectionRelease(Direction.left);
            if (key == LogicalKeyboardKey.keyD ||
                key == LogicalKeyboardKey.arrowRight)
              _onDirectionRelease(Direction.right);
          }
          return KeyEventResult.handled;
        },
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // HUD
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      children: [
                        // Level info
                        Text(
                          'LEVEL ${gameControl.levelManager.currentLevel}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 5),
                        // Player stats (single-player)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '❤️ ${gameControl.player.lives}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Text(
                              '⭐ ${gameControl.player.score}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Text(
                              '🎯 ${gameControl.enemies.length}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Game Canvas
                  Container(
                    width: 400,
                    height: 400,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: CustomPaint(
                      painter: GamePainter(
                        player: gameControl.player,
                        enemies: gameControl.enemies,
                        bullets: gameControl.bullets,
                        gameMap: gameControl.gameMap,
                        playerImage: playerImage,
                        brickWallImage: brickImage,
                        stoneWallImage: stoneImage,
                        grassImage: grassImage,
                        waterImage: waterImage,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // On-screen controls: bottom-left D-pad and bottom-right Fire button
            Positioned(
              left: 12,
              bottom: 12,
              child: SizedBox(
                width: 160,
                height: 160,
                child: Stack(
                  children: [
                    // Up
                    Positioned(
                      top: 0,
                      left: 56,
                      child: _buildControlButton(
                        icon: Icons.keyboard_arrow_up,
                        onDown: () => _onDirectionPress(Direction.up),
                        onUp: () => _onDirectionRelease(Direction.up),
                      ),
                    ),
                    // Left
                    Positioned(
                      top: 56,
                      left: 0,
                      child: _buildControlButton(
                        icon: Icons.keyboard_arrow_left,
                        onDown: () => _onDirectionPress(Direction.left),
                        onUp: () => _onDirectionRelease(Direction.left),
                      ),
                    ),
                    // Right
                    Positioned(
                      top: 56,
                      left: 112,
                      child: _buildControlButton(
                        icon: Icons.keyboard_arrow_right,
                        onDown: () => _onDirectionPress(Direction.right),
                        onUp: () => _onDirectionRelease(Direction.right),
                      ),
                    ),
                    // Down
                    Positioned(
                      top: 112,
                      left: 56,
                      child: _buildControlButton(
                        icon: Icons.keyboard_arrow_down,
                        onDown: () => _onDirectionPress(Direction.down),
                        onUp: () => _onDirectionRelease(Direction.down),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              right: 12,
              bottom: 24,
              child: _buildControlButton(
                icon: Icons.radio_button_checked,
                size: 72,
                onDown: () => gameControl.shoot(),
                onUp: null,
                fillColor: Colors.redAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    double size = 48,
    VoidCallback? onDown,
    VoidCallback? onUp,
    Color fillColor = const Color(0xFF333333),
  }) {
    return GestureDetector(
      onTapDown: (_) {
        if (onDown != null) onDown();
      },
      onTapUp: (_) {
        if (onUp != null) onUp();
      },
      onTapCancel: () {
        if (onUp != null) onUp();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}
