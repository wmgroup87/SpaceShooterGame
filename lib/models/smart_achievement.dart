import 'package:flutter/material.dart';
import 'package:space_shooter_game/models/game_stats.dart';

enum AchievementCategory {
  combat,
  survival,
  collection,
  progression,
  secret,
  social,
}

enum AchievementRarity {
  common,
  uncommon,
  rare,
  epic,
  legendary,
}

class SmartAchievement {
  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final int reward;
  final IconData icon;
  final bool Function(GameStats) checkCondition;
  final AchievementRarity rarity;
  final List<String> prerequisites;
  final bool isProgressive;
  final List<int> progressSteps;
  final bool isHidden;

  bool isUnlocked = false;
  DateTime? unlockedAt;
  double progress = 0.0;

  SmartAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.reward,
    required this.icon,
    required this.checkCondition,
    this.rarity = AchievementRarity.common,
    this.prerequisites = const [],
    this.isProgressive = false,
    this.progressSteps = const [],
    this.isHidden = false,
  });

  void unlock() {
    isUnlocked = true;
    unlockedAt = DateTime.now();
    progress = 1.0;
  }

  // تحديث التقدم للإنجازات التدريجية
  void updateProgress(GameStats stats) {
    if (isProgressive && !isUnlocked) {
      progress = stats.getProgressFor(id);
    }
  }
}
