
import 'package:flutter/material.dart';
import 'direction.dart';
import 'player_tank.dart';
import 'dart:math' as math;
import 'bullet.dart';
import 'game_map.dart';

abstract class Tank {
  double x;
  double y;
  Direction direction;
  double speed;
  Color color;
  bool isAlive;
  final double size = 20;
  // collision hitbox (can be slightly smaller than visual size to avoid sticky collisions)
  double hitbox = 18;
  // frames the tank has been stuck (not moved)
  int stuckFrames = 0;
  // Animation state
  bool isMoving = false;
  double turretAngle = 0.0; // base turret angle in our domain (up=0, right=pi/2 ...)
  int turretAnimRemaining = 0; // frames remaining for turret animation

  Tank({
    required this.x,
    required this.y,
    required this.direction,
    required this.speed,
    required this.color,
    this.isAlive = true,
  });

  void move(GameMap map, List<Tank> allTanks) {
    double newX = x;
    double newY = y;

    switch (direction) {
      case Direction.up:
        newY -= speed;
        break;
      case Direction.down:
        newY += speed;
        break;
      case Direction.left:
        newX -= speed;
        break;
      case Direction.right:
        newX += speed;
        break;
    }

  // Kiểm tra va chạm với biên
  if (newX < 0 || newX > 380 || newY < 0 || newY > 380) return;

  // Kiểm tra va chạm với vật cản (use hitbox)
  if (map.checkCollision(newX, newY, hitbox)) return;

    // Kiểm tra va chạm với các tank khác
    for (var tank in allTanks) {
      if (tank != this && tank.isAlive) {
        if (_checkTankCollision(newX, newY, tank)) {
          // For AI tanks attempt small sidesteps to avoid sticking; don't sidestep player-controlled tanks
          if (this is! PlayerTank) {
            final offsets = [
              [speed, 0.0],
              [-speed, 0.0],
              [0.0, speed],
              [0.0, -speed],
            ];
            for (var off in offsets) {
              double tryX = newX + off[0];
              double tryY = newY + off[1];
              // bounds check
              if (tryX < 0 || tryX > 380 || tryY < 0 || tryY > 380) continue;
              if (map.checkCollision(tryX, tryY, size)) continue;
              bool collides = false;
              for (var other in allTanks) {
                if (other != this && other.isAlive) {
                  if (tryX < other.x + other.size && tryX + size > other.x && tryY < other.y + other.size && tryY + size > other.y) {
                    collides = true;
                    break;
                  }
                }
              }
              if (!collides) {
                x = tryX;
                y = tryY;
                isMoving = true;
                return;
              }
            }
          }
          // no sidestep possible or sidestep disabled for player, abort move
          return;
        }
      }
    }

    x = newX;
    y = newY;
    // mark animation state
    isMoving = true;
  }

  // Advance simple per-frame animations
  void tickAnimation() {
    if (turretAnimRemaining > 0) {
      turretAnimRemaining--;
    }
    // isMoving should be reset by game loop if no movement keys are pressed
    // caller may set isMoving=false between frames when appropriate
  }

  bool _checkTankCollision(double newX, double newY, Tank otherTank) {
    return newX < otherTank.x + otherTank.hitbox &&
        newX + hitbox > otherTank.x &&
        newY < otherTank.y + otherTank.hitbox &&
        newY + hitbox > otherTank.y;
  }

  Bullet? shoot() {
    if (!isAlive) return null;
    
    double bulletX = x + 8;
    double bulletY = y + 8;

    // trigger a short turret animation
    turretAnimRemaining = 8; // 8 frames of animation
    // set turretAngle to current direction base
    switch (direction) {
      case Direction.up:
        turretAngle = 0.0;
        break;
      case Direction.right:
        turretAngle = math.pi / 2;
        break;
      case Direction.down:
        turretAngle = math.pi;
        break;
      case Direction.left:
        turretAngle = -math.pi / 2;
        break;
    }

    return Bullet(
      x: bulletX,
      y: bulletY,
      direction: direction,
      ownerId: hashCode,
    );
  }
}
