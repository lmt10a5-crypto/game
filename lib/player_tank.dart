
import 'package:flutter/material.dart';
import 'tank.dart';
import 'direction.dart';

class PlayerTank extends Tank {
  int lives;
  int score;

  PlayerTank({
    required super.x,
    required super.y,
    Color? tankColor,
  })  : lives = 3,
        score = 0,
        super(
          direction: Direction.up,
          speed: 2,
          color: tankColor ?? Colors.yellow,
        );

  void takeDamage() {
    lives--;
    if (lives <= 0) {
      isAlive = false;
    }
  }
}
