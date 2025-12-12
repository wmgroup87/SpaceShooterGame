import 'package:flame/game.dart';
import 'package:flame/events.dart';

/// Base interface for space shooter games
abstract class BaseSpaceGame extends FlameGame
    with HasCollisionDetection, KeyboardEvents, TapCallbacks, DragCallbacks {
  void addScore(int points);
  Vector2? getPlayerPosition();
  void playerDied();
}
