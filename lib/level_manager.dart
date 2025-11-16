class LevelManager {
  int currentLevel;
  int totalEnemiesDefeated;

  LevelManager({this.currentLevel = 1, this.totalEnemiesDefeated = 0});

  // Tính số lượng tank địch theo level
  int getEnemyCount() {
    // Base 3 at level 1, +1 enemy per additional level
    return 3 + (currentLevel - 1);
  }

  // Tính tốc độ tank địch theo level
  double getEnemySpeed() {
    return 1.5 + (currentLevel - 1) * 0.2; // Mỗi level tăng 0.2 tốc độ
  }

  // Tính thời gian bắn của tank địch (giảm dần = bắn nhanh hơn)
  int getEnemyShootInterval() {
    int interval = 2000 - (currentLevel - 1) * 100; // Mỗi level giảm 0.1s
    return interval < 1000 ? 1000 : interval; // Tối thiểu 1 giây
  }

  // Tính điểm thưởng cho mỗi tank bị tiêu diệt
  int getScorePerKill() {
    return 100 + (currentLevel - 1) * 50; // Level càng cao điểm càng nhiều
  }

  // Tính điểm thưởng hoàn thành level
  int getLevelCompletionBonus() {
    return currentLevel * 500;
  }

  // Tăng level
  void nextLevel() {
    currentLevel++;
  }

  // Reset level
  void reset() {
    currentLevel = 1;
    totalEnemiesDefeated = 0;
  }

  // Thêm số lượng địch bị tiêu diệt
  void addDefeatedEnemy() {
    totalEnemiesDefeated++;
  }

  // Lấy thông tin level hiện tại
  String getLevelInfo() {
    return 'Level $currentLevel - Địch: ${getEnemyCount()} - Tốc độ: ${getEnemySpeed().toStringAsFixed(1)}';
  }
}
