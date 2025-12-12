import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:space_shooter_game/game/challenge_game.dart';

class ChallengePauseButtonComponent extends SpriteComponent
    with HasGameRef<ChallengeGame>, TapCallbacks {
  @override
  void onTapUp(TapUpEvent event) {
    gameRef.pauseGame();
  }
}
