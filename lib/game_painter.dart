import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'player_tank.dart';
import 'enemy_tank.dart';
import 'bullet.dart';
import 'game_map.dart';
import 'tank.dart';
import 'direction.dart';
import 'obstacle.dart';

class GamePainter extends CustomPainter {
  final PlayerTank player;
  // single-player only; player2 removed intentionally
  final List<EnemyTank> enemies;
  final List<Bullet> bullets;
  final GameMap gameMap;
  final ui.Image? playerImage;
  final ui.Image? stoneWallImage;
  final ui.Image? brickWallImage;
  final ui.Image? grassImage;
  final ui.Image? waterImage;

  // persistent render positions to smooth between frames (enemies only)
  static final Map<int, Offset> _renderPos = {};

  GamePainter({
    required this.player,

    required this.enemies,
    required this.bullets,
    required this.gameMap,
    this.playerImage,
    this.stoneWallImage,
    this.brickWallImage,
    this.grassImage,
    this.waterImage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1) Vẽ tất cả obstacle trừ grass (đá, gạch, nước...)
    for (var obstacle in gameMap.obstacles) {
      if (obstacle is Grass)
        continue; // skip grass now, draw later to allow occlusion

      if (obstacle is StoneWall && stoneWallImage != null) {
        final dst = Rect.fromLTWH(
          obstacle.x,
          obstacle.y,
          obstacle.width,
          obstacle.height,
        );
        paintImage(
          canvas: canvas,
          rect: dst,
          image: stoneWallImage!,
          fit: BoxFit.fill,
        );
        continue;
      }
      if (obstacle is BrickWall && brickWallImage != null) {
        final dst = Rect.fromLTWH(
          obstacle.x,
          obstacle.y,
          obstacle.width,
          obstacle.height,
        );
        paintImage(
          canvas: canvas,
          rect: dst,
          image: brickWallImage!,
          fit: BoxFit.fill,
        );
        continue;
      }

      Paint paint = Paint();
      if (obstacle is BrickWall) {
        paint.color = Colors.brown;
      } else if (obstacle is StoneWall) {
        paint.color = Colors.grey;
      } else if (obstacle is Water) {
        if (waterImage != null) {
          final dst = Rect.fromLTWH(
            obstacle.x,
            obstacle.y,
            obstacle.width,
            obstacle.height,
          );
          paintImage(
            canvas: canvas,
            rect: dst,
            image: waterImage!,
            fit: BoxFit.fill,
          );
          continue;
        }
        paint.color = Colors.blue;
      }
      canvas.drawRect(
        Rect.fromLTWH(obstacle.x, obstacle.y, obstacle.width, obstacle.height),
        paint,
      );
    }

    // Prepare smoothing: compute interpolated positions for enemies ONLY
    final Set<int> activeIds = {};
    const double lerpFactor = 0.35;
    for (var enemy in enemies) {
      if (!enemy.isAlive) continue;
      int id = enemy.hashCode;
      activeIds.add(id);
      Offset target = Offset(enemy.x, enemy.y);
      Offset prev = _renderPos[id] ?? target;
      Offset next = Offset(
        prev.dx + (target.dx - prev.dx) * lerpFactor,
        prev.dy + (target.dy - prev.dy) * lerpFactor,
      );
      _renderPos[id] = next;
    }
    // clean up stale enemy entries
    _renderPos.keys
        .where((k) => !activeIds.contains(k))
        .toList()
        .forEach(_renderPos.remove);

    // 2) Vẽ player at exact logical position (no smoothing) and enemies using interpolated positions
    if (player.isAlive) {
      _drawTank(
        canvas,
        player,
        player.x,
        player.y,
      ); // draw player at exact coords
    }
    for (var enemy in enemies) {
      if (enemy.isAlive) {
        Offset p = _renderPos[enemy.hashCode] ?? Offset(enemy.x, enemy.y);
        _drawTank(canvas, enemy, p.dx, p.dy);
      }
    }

    for (var bullet in bullets) {
      if (bullet.isActive) {
        Paint bulletPaint = Paint()..color = Colors.white;
        canvas.drawCircle(Offset(bullet.x, bullet.y), 3, bulletPaint);
      }
    }

    // 3) Vẽ các ô cỏ ở trên cùng để che tank nếu tank ở dưới cỏ
    for (var obstacle in gameMap.obstacles) {
      if (obstacle is! Grass) continue;
      if (grassImage != null) {
        final dst = Rect.fromLTWH(
          obstacle.x,
          obstacle.y,
          obstacle.width,
          obstacle.height,
        );
        paintImage(
          canvas: canvas,
          rect: dst,
          image: grassImage!,
          fit: BoxFit.fill,
        );
        continue;
      }
      Paint grassPaint = Paint()..color = Colors.green;
      canvas.drawRect(
        Rect.fromLTWH(obstacle.x, obstacle.y, obstacle.width, obstacle.height),
        grassPaint,
      );
    }
  }

  // changed signature to accept draw coordinates (smoothed for enemies; exact for player)
  void _drawTank(Canvas canvas, Tank tank, double drawX, double drawY) {
    const double size = 20.0;

    double centerX = drawX + size / 2;
    double centerY = drawY + size / 2;

    bool drewImage = false;

    // Player image
    if (identical(tank, player) && playerImage != null) {
      final img = playerImage!;
      double angle = _directionToAngle(tank.direction);
      canvas.save();
      canvas.translate(centerX, centerY);
      canvas.rotate(angle);
      final dst = Rect.fromLTWH(-size / 2, -size / 2, size, size);
      paintImage(canvas: canvas, rect: dst, image: img, fit: BoxFit.fill);
      canvas.restore();
      drewImage = true;
    }

    // Enemy image
    if (tank is EnemyTank && tank.image != null) {
      final img = tank.image!;
      double angle = _directionToAngle(tank.direction);
      canvas.save();
      canvas.translate(centerX, centerY);
      canvas.rotate(angle);
      final dst = Rect.fromLTWH(-size / 2, -size / 2, size, size);
      paintImage(canvas: canvas, rect: dst, image: img, fit: BoxFit.fill);
      canvas.restore();
      drewImage = true;
    }

    // Fallback rectangle (use drawX/drawY)
    if (!drewImage) {
      Paint tankPaint = Paint()..color = tank.color;
      canvas.drawRect(Rect.fromLTWH(drawX, drawY, size, size), tankPaint);
    }

    // Barrel/turret intentionally omitted (player and enemy tanks have no barrel)
  }

  double _directionToAngle(Direction d) {
    switch (d) {
      case Direction.up:
        return 0.0;
      case Direction.right:
        return math.pi / 2;
      case Direction.down:
        return math.pi;
      case Direction.left:
        return -math.pi / 2;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
