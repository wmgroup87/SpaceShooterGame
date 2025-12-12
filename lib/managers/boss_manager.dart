import 'package:flame/cache.dart';
import 'package:space_shooter_game/game/components/big_boss_component.dart';
import 'package:space_shooter_game/game/space_shooter_game.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';

class BossManager {
  Future<void> preloadAssets(Images images) async {
    await images.loadAll([
      'big_enemy1.png',
      'big_enemy2.png',
      'big_enemy3.png',
      'big_enemy4.png',
      'big_enemy5.png',
      'big_enemy6.png',
      'bullet_boss1.png',
      'bullet_boss2.png',
      'bullet_boss3.png',
      'bullet_boss4.png',
      'bullet_boss5.png',
      'missile_boss1.png',
      'missile_boss2.png',
      'missile_boss3.png',
      'missile_boss4.png',
      'missile_boss5.png',
    ]);
  }

  BigBossComponent createBoss() {
    return BigBossComponent();
  }

  List<PowerUpMessage> buildBossMessages(
    BigBossComponent boss,
    FirebaseUpdateManager updateManager,
    int level,
  ) {
    final messages = <PowerUpMessage>[];
    final bossName = boss.getBossName();
    messages.add(PowerUpMessage('تحذير: $bossName قادم!'));

    if (updateManager.isNewBossAvailable && level >= 9) {
      messages.add(PowerUpMessage('🆕 بوس جديد بقدرات خاصة!'));
      messages.add(PowerUpMessage(boss.getBossDescription()));
    }
    return messages;
  }
}
