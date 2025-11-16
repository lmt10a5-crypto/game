import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'player_tank.dart';
import 'enemy_tank.dart';
import 'bullet.dart';
import 'game_map.dart';
import 'tank.dart';
import 'level_manager.dart';
import 'direction.dart';
import 'sound_manager.dart';
// ignore: unused_import
import 'dart:math';

// A small controller to centralize game state operations: high score, level progression,
// and full game logic (movement, AI spawning, collisions, bullets).
class GameControl {
  final LevelManager levelManager;

  // Runtime game objects
  late PlayerTank player;
  List<EnemyTank> enemies = [];
  List<Bullet> bullets = [];
  late GameMap gameMap;

  // Input state (virtual buttons or keyboard)
  final Set<Direction> pressedDirections = {};

  // State flags visible to UI
  bool isLevelTransition = false;
  bool isGameOver = false;
  bool isLevelComplete = false;

  GameControl({LevelManager? manager})
    : levelManager = manager ?? LevelManager();

  // High score helpers (kept from previous file)
  static const String _kHighScoreKey = 'high_score';

  Future<int> getHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kHighScoreKey) ?? 0;
  }

  Future<void> trySetHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_kHighScoreKey) ?? 0;
    if (score > current) {
      await prefs.setInt(_kHighScoreKey, score);
    }
  }

  // Initialize a new game session (or level)
  Future<void> init() async {
    player = PlayerTank(x: 170, y: 360);
    gameMap = GameMap(level: levelManager.currentLevel);
    enemies.clear();
    bullets.clear();
    isGameOver = false;
    isLevelComplete = false;
    isLevelTransition = false;
    _spawnEnemies();
    // one-shot start sfx
    SoundManager().playSfx('start.mp3');
  }

  // Spawning logic (tries safe spawn positions, loads enemy images async)
  void _spawnEnemies() {
    enemies.clear();

    int enemyCount = levelManager.getEnemyCount();
    double enemySpeed = levelManager.getEnemySpeed();
    int shootInterval = levelManager.getEnemyShootInterval();

    List<Map<String, double>> safeSpawnPoints = [
      {'x': 20, 'y': 20},
      {'x': 180, 'y': 20},
      {'x': 360, 'y': 20},
      {'x': 20, 'y': 180},
      {'x': 360, 'y': 180},
      {'x': 180, 'y': 160},
      {'x': 100, 'y': 20},
      {'x': 260, 'y': 20},
      {'x': 20, 'y': 100},
    ];

    int spawned = 0;
    for (var point in safeSpawnPoints) {
      if (spawned >= enemyCount) break;
      double spawnX = point['x']!;
      double spawnY = point['y']!;
      if (_isSafeSpawnPosition(spawnX, spawnY)) {
        var enemy = EnemyTank(
          x: spawnX,
          y: spawnY,
          speed: enemySpeed,
          shootInterval: shootInterval,
        );
        enemies.add(enemy);
        // wire AI to add bullets into this controller
        enemy.startAI(_addBullet, gameMap, _getAllTanks);

        // load image in background and apply
        EnemyTank.create(
              x: spawnX,
              y: spawnY,
              speed: enemySpeed,
              shootInterval: shootInterval,
            )
            .then((loaded) {
              enemy.image = loaded.image;
            })
            .catchError((_) {});
        spawned++;
      }
    }

    // Nếu vẫn chưa đủ số lượng cần spawn, thử spawn ngẫu nhiên trong vùng "top"
    if (spawned < enemyCount) {
      final rand = Random();
      int attempts = 0;
      // grid-aligned positions giúp tránh đụng map/obstacle nhiều hơn
      while (spawned < enemyCount && attempts < 1000) {
        attempts++;
        // spawn ở vùng phía trên (y < 200) để tránh bắt spawn ngay chỗ người chơi
        double gx = rand.nextInt(18).toDouble(); // 0..17 grid col
        double gy = rand.nextInt(8).toDouble(); // 0..7 grid row (top area)
        double spawnX = gx * 20.0 + 10.0; // center of tile
        double spawnY = gy * 20.0 + 10.0;
        if (_isSafeSpawnPosition(spawnX, spawnY)) {
          var enemy = EnemyTank(
            x: spawnX,
            y: spawnY,
            speed: enemySpeed,
            shootInterval: shootInterval,
          );
          enemies.add(enemy);
          enemy.startAI(_addBullet, gameMap, _getAllTanks);
          EnemyTank.create(
                x: spawnX,
                y: spawnY,
                speed: enemySpeed,
                shootInterval: shootInterval,
              )
              .then((loaded) {
                enemy.image = loaded.image;
              })
              .catchError((_) {});
          spawned++;
        }
      }
    }
  }

  bool _isSafeSpawnPosition(double x, double y) {
    for (double dx = -10; dx <= 30; dx += 10) {
      for (double dy = -10; dy <= 30; dy += 10) {
        if (gameMap.checkCollision(x + dx, y + dy, 20)) {
          return false;
        }
      }
    }
    return true;
  }

  // Input API (used by GameScreen via keyboard or touch)
  void pressDirection(Direction d) => pressedDirections.add(d);
  void releaseDirection(Direction d) => pressedDirections.remove(d);

  // Player shoot wrapper
  void shoot() {
    if (player.isAlive) {
      Bullet? b = player.shoot();
      if (b != null) {
        bullets.add(b);
        SoundManager().playSfx('bulletCrack.mp3');
      }
    }
  }

  void _addBullet(Bullet b) {
    bullets.add(b);
  }

  List<Tank> _getAllTanks() {
    List<Tank> all = [player];
    all.addAll(enemies);
    return all;
  }

  // Main per-frame update called by UI loop
  void update() {
    if (isLevelTransition) return;

    List<Tank> allTanks = _getAllTanks();

    // Player movement from pressedDirections (simple priority: last set ordering not stored,
    // so allow diagonal suppression by order)
    if (pressedDirections.contains(Direction.up)) {
      player.direction = Direction.up;
      player.move(gameMap, allTanks);
    } else if (pressedDirections.contains(Direction.down)) {
      player.direction = Direction.down;
      player.move(gameMap, allTanks);
    }
    if (pressedDirections.contains(Direction.left)) {
      player.direction = Direction.left;
      player.move(gameMap, allTanks);
    } else if (pressedDirections.contains(Direction.right)) {
      player.direction = Direction.right;
      player.move(gameMap, allTanks);
    }

    // Bullets movement and collisions
    for (var bullet in bullets) {
      bullet.move();
      gameMap.handleBulletCollision(bullet);

      for (var enemy in enemies) {
        if (enemy.isAlive &&
            (bullet.ownerId == player.hashCode) &&
            _checkHit(bullet, enemy.x, enemy.y)) {
          enemy.isAlive = false;
          enemy.dispose();
          bullet.isActive = false;
          SoundManager().playSfx('tankCrack.mp3');

          int scoreGain = levelManager.getScorePerKill();
          levelManager.addDefeatedEnemy();
          if (bullet.ownerId == player.hashCode) {
            player.score += scoreGain;
          }
        }
      }

      if (player.isAlive &&
          bullet.ownerId != player.hashCode &&
          _checkHit(bullet, player.x, player.y)) {
        player.takeDamage();
        bullet.isActive = false;
      }
    }

    bullets.removeWhere((b) => !b.isActive);
    enemies.removeWhere((e) => !e.isAlive);

    // Enemies step
    List<Tank> allTanksForEnemies = _getAllTanks();
    for (var enemy in enemies) {
      enemy.step(gameMap, allTanksForEnemies);
    }

    // Check level/game conditions
    if (!player.isAlive) {
      isGameOver = true;
      isLevelTransition = true;
      SoundManager().stopBgm();
      SoundManager().playSfx('playerCrack.mp3');
      trySetHighScore(player.score);
    } else if (enemies.isEmpty) {
      isLevelComplete = true;
      isLevelTransition = true;
      int bonus = levelManager.getLevelCompletionBonus();
      player.score += bonus;
      trySetHighScore(player.score);
      SoundManager().stopBgm();
      SoundManager().playSfx('prop.mp3');
    }
  }

  bool _checkHit(Bullet bullet, double tankX, double tankY) {
    return bullet.x > tankX &&
        bullet.x < tankX + 20 &&
        bullet.y > tankY &&
        bullet.y < tankY + 20;
  }

  // Called by UI when user confirms next level
  void nextLevel() {
    levelManager.nextLevel();
    bullets.clear();
    if (player.isAlive && player.lives < 3) {
      player.lives++;
    }
    player.x = 170;
    player.y = 360;
    gameMap = GameMap(level: levelManager.currentLevel);
    _spawnEnemies();
    isLevelTransition = false;
    isLevelComplete = false;
  }

  // Called by UI to return to menu or restart; resets level manager
  void resetAll() {
    levelManager.reset();
    init();
  }
}
