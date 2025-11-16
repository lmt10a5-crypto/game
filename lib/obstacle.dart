
abstract class Obstacle {
  double x;
  double y;
  double width;
  double height;
  bool isDestructible;

  Obstacle({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.isDestructible,
  });

  bool checkCollision(double px, double py, double size) {
    return px < x + width &&
        px + size > x &&
        py < y + height &&
        py + size > y;
  }
}
class BrickWall extends Obstacle {
  BrickWall({required super.x, required super.y})
      : super(width: 20, height: 20, isDestructible: true);
}
class StoneWall extends Obstacle {
  StoneWall({required super.x, required super.y})
      : super(width: 20, height: 20, isDestructible: false);
}
class Water extends Obstacle {
  Water({required super.x, required super.y})
      : super(width: 20, height: 20, isDestructible: false);
}
class Grass extends Obstacle {
  Grass({required super.x, required super.y})
      : super(width: 20, height: 20, isDestructible: false);
}