
import 'obstacle.dart';
import 'bullet.dart';
import 'dart:math';

class GameMap {
  List<Obstacle> obstacles = [];
  final int level;
  // grid occupancy to avoid adjacent tiles
  final Set<String> _occupied = {};
  static const double _tile = 20.0;
  static const int _cols = 20; // 400 / 20
  static const int _rows = 20;

  GameMap({this.level = 1}) {
    _generateMap();
  }

  String _key(int gx, int gy) => '$gx,$gy';

  bool _inBounds(int gx, int gy) => gx >= 0 && gy >= 0 && gx < _cols && gy < _rows;

  bool _canPlaceAtGrid(int gx, int gy) {
    if (!_inBounds(gx, gy)) return false;
    for (int dx = -1; dx <= 1; dx++) {
      for (int dy = -1; dy <= 1; dy++) {
        int nx = gx + dx;
        int ny = gy + dy;
        if (!_inBounds(nx, ny)) continue;
        if (_occupied.contains(_key(nx, ny))) return false;
      }
    }
    return true;
  }

  void _markOccupied(int gx, int gy) {
    if (_inBounds(gx, gy)) _occupied.add(_key(gx, gy));
  }

  int _gx(double x) => (x / _tile).round();
  int _gy(double y) => (y / _tile).round();

  bool _tryAddBrick(double x, double y) {
    int gx = _gx(x);
    int gy = _gy(y);
    if (_canPlaceAtGrid(gx, gy)) {
      obstacles.add(BrickWall(x: gx * _tile, y: gy * _tile));
      _markOccupied(gx, gy);
      return true;
    }
    return false;
  }

  bool _tryAddStone(double x, double y) {
    int gx = _gx(x);
    int gy = _gy(y);
    if (_canPlaceAtGrid(gx, gy)) {
      obstacles.add(StoneWall(x: gx * _tile, y: gy * _tile));
      _markOccupied(gx, gy);
      return true;
    }
    return false;
  }

  bool _tryAddWater(double x, double y) {
    int gx = _gx(x);
    int gy = _gy(y);
    if (_canPlaceAtGrid(gx, gy)) {
      obstacles.add(Water(x: gx * _tile, y: gy * _tile));
      _markOccupied(gx, gy);
      return true;
    }
    return false;
  }

  bool _tryAddGrass(double x, double y) {
    int gx = _gx(x);
    int gy = _gy(y);
    if (_canPlaceAtGrid(gx, gy)) {
      obstacles.add(Grass(x: gx * _tile, y: gy * _tile));
      _markOccupied(gx, gy);
      return true;
    }
    return false;
  }

  // Direct add helpers (ignore adjacency rules) - used for exact layout reproduction
  void _forceAddBrick(int gx, int gy) {
    obstacles.add(BrickWall(x: gx * _tile, y: gy * _tile));
    _markOccupied(gx, gy);
  }

  void _forceAddStone(int gx, int gy) {
    obstacles.add(StoneWall(x: gx * _tile, y: gy * _tile));
    _markOccupied(gx, gy);
  }

  void _forceAddWater(int gx, int gy) {
    obstacles.add(Water(x: gx * _tile, y: gy * _tile));
    _markOccupied(gx, gy);
  }

  void _forceAddGrass(int gx, int gy) {
    obstacles.add(Grass(x: gx * _tile, y: gy * _tile));
    _markOccupied(gx, gy);
  }

  void _generateMap() {
    // Use the exact level-1 layout for all levels (as requested).
    // This makes every map from level 2 onward identical to level 1.
    if (level >= 1) {
      _applyExactLayout();
      return;
    }

    // (fallback - unused) For completeness keep the old maze generator
    // For level >= 2 generate a maze-like layout for bricks, then add decorations
    _generateMaze(level);

    // Add progressive decorations scaled by level (level 1 -> base only)
    int extra = level - 1;
    for (int e = 1; e <= extra; e++) {
      // Add vertical brick pillars moving inward with level
      double xLeft = 20.0 + (e * 10);
      double xRight = 380.0 - 40.0 - (e * 10);
      for (int k = 0; k < 4 + (e ~/ 2); k++) {
        double y = 60 + k * 40;
        if (y < 360) {
          _tryAddBrick(xLeft, y);
          _tryAddBrick(xRight, y);
        }
      }

      // Add stone clusters that grow with level around center
      double cx = 180.0 + (e % 3 - 1) * 20.0; // shift left/center/right
      double cy = 160.0 + (e % 2) * 10.0;
      int stoneCount = 2 + (e ~/ 2);
      for (int s = 0; s < stoneCount; s++) {
        _tryAddStone(cx + s * 20, cy);
        if (s % 2 == 0) _tryAddStone(cx + s * 20, cy + 20);
      }

      // Every 2 levels, add a short water channel to increase navigation difficulty
      if (e % 2 == 0) {
        for (int w = 0; w < 3 + (e ~/ 3); w++) {
          double wx = 100.0 + w * 20.0 + (e % 3) * 10.0;
          double wy = 260.0 - (e % 4) * 8.0;
          _tryAddWater(wx, wy);
        }
      }

      // Add some staggered brick islands for maze feeling
      double baseX = 60 + (e * 12) % 220;
      double baseY = 200 - (e * 6) % 80;
      for (int b = 0; b < 3 + (e ~/ 3); b++) {
        _tryAddBrick(baseX + b * 20, baseY + (b % 2) * 20);
      }
    }
  }

  void _generateMaze(int seed) {
    // world grid: _cols x _rows
    int mazeW = (_cols - 1) ~/ 2; // e.g., 9
    int mazeH = (_rows - 1) ~/ 2; // e.g., 9

    // initialize world passage grid
    List<List<bool>> passage = List.generate(_cols, (_) => List.filled(_rows, false));

    final rand = Random(seed);

    List<List<bool>> visited = List.generate(mazeW, (_) => List.filled(mazeH, false));

    // start at center-ish
    int sx = mazeW ~/ 2;
    int sy = mazeH ~/ 2;

    List<List<int>> stack = [];
    stack.add([sx, sy]);
    visited[sx][sy] = true;
    passage[sx * 2 + 1][sy * 2 + 1] = true;

    while (stack.isNotEmpty) {
      var cur = stack.last;
      int cx = cur[0];
      int cy = cur[1];
      List<List<int>> dirs = [];
      if (cx > 0 && !visited[cx - 1][cy]) dirs.add([ -1, 0]);
      if (cx < mazeW - 1 && !visited[cx + 1][cy]) dirs.add([ 1, 0]);
      if (cy > 0 && !visited[cx][cy - 1]) dirs.add([ 0, -1]);
      if (cy < mazeH - 1 && !visited[cx][cy + 1]) dirs.add([ 0, 1]);

      if (dirs.isNotEmpty) {
        var d = dirs[rand.nextInt(dirs.length)];
        int nx = cx + d[0];
        int ny = cy + d[1];
        // carve passage between (cx,cy) and (nx,ny)
        int wx = cx * 2 + 1;
        int wy = cy * 2 + 1;
        int wx2 = nx * 2 + 1;
        int wy2 = ny * 2 + 1;
        int bx = (wx + wx2) ~/ 2;
        int by = (wy + wy2) ~/ 2;
        passage[wx][wy] = true;
        passage[bx][by] = true;
        passage[wx2][wy2] = true;
        visited[nx][ny] = true;
        stack.add([nx, ny]);
      } else {
        stack.removeLast();
      }
    }

    // ensure spawn area (bottom center) is clear: approximate player start at x=170,y=360 -> gx~9,gy~18
    int spawnGX = (_gx(170)).clamp(0, _cols - 1);
    int spawnGY = (_gy(360)).clamp(0, _rows - 1);
    for (int dx = -2; dx <= 2; dx++) {
      for (int dy = -2; dy <= 2; dy++) {
        int gx = spawnGX + dx;
        int gy = spawnGY + dy;
        if (gx >= 0 && gx < _cols && gy >= 0 && gy < _rows) passage[gx][gy] = true;
      }
    }

    // Place bricks where passage is false (walls)
    for (int gx = 0; gx < _cols; gx++) {
      for (int gy = 0; gy < _rows; gy++) {
        if (!passage[gx][gy]) {
          // place brick
          _forceAddBrick(gx, gy);
        }
      }
    }

    // Add a few decorative stones and grass near passages
    for (int i = 0; i < 8; i++) {
      int gx = rand.nextInt(_cols);
      int gy = rand.nextInt(_rows);
      if (passage[gx][gy]) _tryAddGrass(gx * _tile, gy * _tile);
    }
  }

  // Reproduce the screenshot layout approximately on the 20px grid.
  void _applyExactLayout() {
    // Clear occupancy first
    _occupied.clear();
    obstacles.clear();

    // Based on the screenshot, we place water bands, brick walls, grass patches and small stone blocks.
    // Coordinates chosen to match the visible arrangement (grid indices)

    // Top water band (grid y=3)
  for (int gx = 6; gx <= 13; gx++) { _forceAddWater(gx, 3); }

    // Middle water band (grid y=7)
  for (int gx = 6; gx <= 13; gx++) { _forceAddWater(gx, 7); }

    // Brick corridors and islands (manually placed to mimic screenshot)
    List<List<int>> bricks = [
      // top-right cluster
      [6,0],[7,0],[8,0],[9,0],[10,0],[11,0],[12,0],[13,0],
      [7,1],[8,1],[9,1],[10,1],[11,1],[12,1],
      // islands around first water band
      [5,4],[6,4],[7,4],[8,4],[9,4],[10,4],[11,4],[12,4],
      // connectors and small corridors
      [4,6],[5,6],[6,6],[9,6],[10,6],[11,6],[12,6],[13,6],
      [6,8],[7,8],[8,8],[9,8],[10,8],[11,8],[12,8],
      // middle-lower region
      [3,11],[4,11],[5,11],[6,11],[7,11],[8,11],[9,11],[10,11],[11,11],[12,11],
      [3,12],[4,12],[5,12],[9,12],[10,12],[11,12],[12,12],
      // right-side verticals and small ledges
      [14,9],[15,9],[14,10],[15,10],[16,10],[16,11],[16,12],
      // bottom-left stripe and small obstacles
      [1,15],[2,15],[1,16],[2,16],[3,16],[4,16],[5,16],
      [8,14],[9,14],[10,14]
    ];
    for (var b in bricks) { _forceAddBrick(b[0], b[1]); }

    // Grass clusters (edges)
    List<List<int>> grasses = [
      [1,2],[2,2],[2,3],[2,4],[3,2],[3,3],[3,4],
      [15,2],[16,2],[15,3],[16,3],[14,2]
    ];
    for (var g in grasses) { _forceAddGrass(g[0], g[1]); }

    // Stone (the light blocks) near center and right
    List<List<int>> stones = [
      [10,5],[11,5],[12,5],[9,8],[10,8],[13,5]
    ];
    for (var s in stones) { _forceAddStone(s[0], s[1]); }

    // bottom-left stripes (the gray tiles in screenshot)
    _forceAddBrick(1,15);
    _forceAddBrick(2,15);
    _forceAddBrick(1,16);

    // small decorative bricks around base
    _forceAddBrick(9,14);
    _forceAddBrick(10,14);
  }

  // Note: presets removed; level 1 uses exact layout, level>=2 uses maze generator

  bool checkCollision(double x, double y, double size) {
    for (var obstacle in obstacles) {
      if (obstacle is! Grass && obstacle.checkCollision(x, y, size)) {
        return true;
      }
    }
    return false;
  }

  void handleBulletCollision(Bullet bullet) {
    obstacles.removeWhere((obstacle) {
      if (obstacle.checkCollision(bullet.x, bullet.y, 4)) {
        bullet.isActive = false;
        return obstacle.isDestructible;
      }
      return false;
    });
  }
}
