import '../game/space_shooter_game.dart';

class GameStats {
  int enemiesKilled = 0;
  int survivalTime = 0; // بالثواني
  int totalGemsCollected = 0;
  int currentScore = 0;
  int currentLevel = 0;
  int missilesUsed = 0;
  int powerUpsCollected = 0;
  int perfectHits = 0; // إصابات مثالية
  int consecutiveKills = 0; // قتل متتالي
  bool usedCompanionShip = false;

  // للإنجازات السرية
  List<String> specialActions = [];

  // تحديث الإحصائيات من اللعبة
  void updateFromGame(SpaceShooterGame game) {
    // استخدم البيانات المتاحة من لعبتك
    // currentScore = game.score; // إذا كان متاح
    // currentLevel = game.level; // إذا كان متاح
  }

  double getProgressFor(String achievementId) {
    switch (achievementId) {
      case 'gem_collector':
        return (totalGemsCollected / 1000.0).clamp(0.0, 1.0);
      case 'destroyer':
        return (enemiesKilled / 100.0).clamp(0.0, 1.0);
      case 'survivor_5min':
        return (survivalTime / 300.0).clamp(0.0, 1.0);
      default:
        return 0.0;
    }
  }

  // إعادة تعيين الإحصائيات
  void reset() {
    enemiesKilled = 0;
    survivalTime = 0;
    currentScore = 0;
    currentLevel = 0;
    missilesUsed = 0;
    powerUpsCollected = 0;
    perfectHits = 0;
    consecutiveKills = 0;
    usedCompanionShip = false;
    specialActions.clear();
  }
}
