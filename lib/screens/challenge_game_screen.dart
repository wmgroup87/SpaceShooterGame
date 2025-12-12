import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:space_shooter_game/game/challenge_game.dart';
import 'package:space_shooter_game/models/daily_challenge.dart';
import 'package:space_shooter_game/widgets/game_over_overlay.dart';
import 'package:space_shooter_game/widgets/pause_menu_overlay.dart';
import 'package:space_shooter_game/widgets/challenge_victory_overlay.dart';
import 'package:space_shooter_game/widgets/challenge_expired_overlay.dart';

class ChallengeGameScreen extends StatelessWidget {
  final DailyChallenge challenge;

  const ChallengeGameScreen({super.key, required this.challenge});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameWidget<ChallengeGame>(
        game: ChallengeGame(challenge: challenge),
        overlayBuilderMap: {
          'gameOver': (context, game) => GameOverOverlay(game: game),
          'pauseMenu': (context, game) => PauseMenuOverlay(game: game),
          'challengeVictory': (context, game) => ChallengeVictoryOverlay(
                game: game,
                challenge: challenge,
              ),
          'challengeExpired': (context, game) => ChallengeExpiredOverlay(
                game: game,
              ),
        },
        initialActiveOverlays: const [],
      ),
    );
  }
}
