
import 'direction.dart';

class Bullet {
  double x;
  double y;
  Direction direction;
  double speed;
  bool isActive;
  int ownerId;

  Bullet({
    required this.x,
    required this.y,
    required this.direction,
    required this.ownerId,
  })  : speed = 4,
        isActive = true;

  void move() {
    switch (direction) {
      case Direction.up:
        y -= speed;
        break;
      case Direction.down:
        y += speed;
        break;
      case Direction.left:
        x -= speed;
        break;
      case Direction.right:
        x += speed;
        break;
    }

    if (x < 0 || x > 400 || y < 0 || y > 400) {
      isActive = false;
    }
  }
}
