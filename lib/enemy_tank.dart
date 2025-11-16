// lib/models/enemy_tank.dart

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tank.dart';
import 'bullet.dart';
import 'direction.dart';
import 'game_map.dart';

class EnemyTank extends Tank {
  Timer? moveTimer;
  Timer? shootTimer;
  int shootInterval; // Thời gian bắn (milliseconds)
  final Random _random = Random();
  // cooldown between direction changes (ms)
  int directionChangeCooldown = 300; // don't change direction more often than this
  int _lastDirectionChange = 0;
  ui.Image? image;

  EnemyTank({
    required super.x,
    required super.y,
    super.speed = 1.5,
    this.shootInterval = 2000,
    this.image,
  }) : super(
          direction: Direction.values[Random().nextInt(4)],
          color: Colors.red,
        );

  /// Create an EnemyTank and load a random enemy image from assets.
  static Future<EnemyTank> create({required double x, required double y, double speed = 1.5, int shootInterval = 2000}) async {
    ui.Image? loaded;
    final files = [
      'assets/image/Xe tăng địch 1.png',
      'assets/image/Xe tăng địch 2.png',
      'assets/image/Xe tăng địch 3.png',
    ];
    try {
      final rnd = Random();
      final choice = files[rnd.nextInt(files.length)];
      final data = await rootBundle.load(choice);
      final bytes = data.buffer.asUint8List();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      loaded = frame.image;
    } catch (e) {
      loaded = null;
    }

    return EnemyTank(x: x, y: y, speed: speed, shootInterval: shootInterval, image: loaded);
  }

  void startAI(Function(Bullet) onShoot, GameMap map, Function() getAllTanks) {
    // Use a slower timer to handle higher-level AI decisions (direction choices)
    // Actual movement will be done every frame by calling move() from the game loop.
    moveTimer = Timer.periodic(const Duration(milliseconds: 220), (timer) {
      if (!isAlive) {
        timer.cancel();
        return;
      }
      int now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastDirectionChange >= directionChangeCooldown) {
        // Occasionally change direction to make movement less predictable
        if (_random.nextDouble() < 0.22) {
          direction = Direction.values[_random.nextInt(4)];
          _lastDirectionChange = now;
        }
      }
    });

    shootTimer = Timer.periodic(Duration(milliseconds: shootInterval), (timer) {
      if (!isAlive) {
        timer.cancel();
        return;
      }

      Bullet? bullet = shoot();
      if (bullet != null) {
        onShoot(bullet);
      }
    });
  }

  /// Optional per-frame AI step. Caller should provide the game map and all tanks
  /// so movement collision checks work. This allows smooth per-frame movement
  /// while keeping direction changes decided at a lower frequency.
  void step(GameMap map, List<Tank> allTanks) {
    if (!isAlive) return;
    move(map, allTanks);
  }

  void dispose() {
    moveTimer?.cancel();
    shootTimer?.cancel();
  }
}