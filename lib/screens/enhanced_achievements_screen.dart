import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';
import 'package:space_shooter_game/models/achievement_model.dart';
import 'package:velocity_x/velocity_x.dart';

class EnhancedAchievementsScreen extends StatefulWidget {
  const EnhancedAchievementsScreen({super.key});

  @override
  State<EnhancedAchievementsScreen> createState() =>
      _EnhancedAchievementsScreenState();
}

class _EnhancedAchievementsScreenState extends State<EnhancedAchievementsScreen>
    with TickerProviderStateMixin {
  final FirebaseUpdateManager updateManager = Get.find();

  final AchievementManager achievementManager = Get.find();

  late AnimationController _animationController;
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade900, Colors.black],
          ),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 65),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          -3 *
                              math.sin(_animationController.value *
                                  math.pi *
                                  2), // حركة أفقية
                          0, // لا توجد حركة عمودية
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios,
                          color: Colors.white,
                          size: 28,
                        ),
                      );
                    },
                  ).onTap(() => Get.back()),
                  'المهام والإنجازات'.text.white.size(25).bold.make(),
                  AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          0,
                          -3 *
                              math.sin(
                                  _animationController.value * math.pi * 2),
                          // حركة عمودية
                        ),
                        child: const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 28,
                        ),
                      );
                    },
                  ).onTap(
                    () async {
                      // إعادة إنشاء المهام من Firebase
                      await achievementManager.refreshAchievements();
                    },
                  ),
                ],
              ),
            ),
            DefaultTabController(
              length: 2, // تغيير إلى تابين فقط (يومية وأسبوعية)
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 120),
                    child: _buildStatsHeader(),
                  ),
                  TabBar(
                    labelColor: Colors.amber,
                    unselectedLabelColor: Colors.white60,
                    indicatorColor: Colors.amber,
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.today, size: 18),
                            const SizedBox(width: 8),
                            Obx(() => Text(
                                  'يومية (${achievementManager.completedDailyCount}/${achievementManager.dailyAchievements.length})',
                                  style: const TextStyle(fontSize: 12),
                                )),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_view_week, size: 18),
                            const SizedBox(width: 8),
                            Obx(() => Text(
                                  'أسبوعية (${achievementManager.completedWeeklyCount}/${achievementManager.weeklyAchievements.length})',
                                  style: const TextStyle(fontSize: 12),
                                )),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildDailyAchievementsList(),
                        _buildWeeklyAchievementsList(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade800.withOpacity(0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.blue.shade400, width: 1),
      ),
      child: Column(
        children: [
          const Text(
            'إحصائيات الإنجازات',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Obx(() {
            final totalDaily = achievementManager.dailyAchievements.length;
            final completedDaily = achievementManager.completedDailyCount;
            final totalWeekly = achievementManager.weeklyAchievements.length;
            final completedWeekly = achievementManager.completedWeeklyCount;

            final totalCompleted = completedDaily + completedWeekly;
            final totalAchievements = totalDaily + totalWeekly;
            final completionPercentage = totalAchievements > 0
                ? ((totalCompleted / totalAchievements) * 100).round()
                : 0;

            final totalRewards = achievementManager.totalDailyRewards +
                achievementManager.totalWeeklyRewards;

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatCard(
                  'مكتملة',
                  '$totalCompleted/$totalAchievements',
                  Icons.check_circle,
                  Colors.green,
                ),
                _buildStatCard(
                  'نسبة الإكمال',
                  '$completionPercentage%',
                  Icons.pie_chart,
                  Colors.blue,
                ),
                _buildStatCard(
                  'مكافآت مكتسبة',
                  '$totalRewards',
                  Icons.diamond,
                  Colors.amber,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyAchievementsList() {
    return Obx(() {
      final achievements = achievementManager.dailyAchievements;

      if (achievementManager.isLoading.value) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'جاري تحميل المهام اليومية...',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        );
      }

      if (achievements.isEmpty) {
        return _buildEmptyState('لا توجد مهام يومية متاحة', Icons.today);
      }

      return RefreshIndicator(
        onRefresh: () async {
          await achievementManager.refreshAchievements();
        },
        child: ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: achievements.length + 1, // +1 للوقت المتبقي
          itemBuilder: (context, index) {
            if (index == 0) {
              // عرض الوقت المتبقي
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.orange.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time,
                        color: Colors.orange, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'تجديد المهام اليومية',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Obx(() => Text(
                                'الوقت المتبقي: ${achievementManager.dailyTimeRemaining.value}',
                                style: const TextStyle(
                                  color: Colors.orange,
                                  fontSize: 14,
                                ),
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            return _buildAchievementCard(achievements[index - 1]);
          },
        ),
      );
    });
  }

  Widget _buildWeeklyAchievementsList() {
    return Obx(() {
      final achievements = achievementManager.weeklyAchievements;

      if (achievementManager.isLoading.value) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'جاري تحميل المهام الأسبوعية...',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        );
      }

      if (achievements.isEmpty) {
        return _buildEmptyState(
            'لا توجد مهام أسبوعية متاحة', Icons.calendar_view_week);
      }

      return RefreshIndicator(
        onRefresh: () async {
          await achievementManager.refreshAchievements();
        },
        child: ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: achievements.length + 1, // +1 للوقت المتبقي
          itemBuilder: (context, index) {
            if (index == 0) {
              // عرض الوقت المتبقي
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.purple.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        color: Colors.purple, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'تجديد المهام الأسبوعية',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Obx(() => Text(
                                'الوقت المتبقي: ${achievementManager.weeklyTimeRemaining.value}',
                                style: const TextStyle(
                                  color: Colors.purple,
                                  fontSize: 14,
                                ),
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            return _buildAchievementCard(achievements[index - 1]);
          },
        ),
      );
    });
  }

  Widget _buildAchievementCard(Achievement achievement) {
    final isCompleted = achievement.isCompleted;
    final isExpired = achievement.isExpired;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: isCompleted
          ? Colors.green.shade900.withOpacity(0.5)
          : isExpired
              ? Colors.red.shade900.withOpacity(0.3)
              : Colors.blueGrey.shade900.withOpacity(0.7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: isCompleted
              ? Colors.green.shade400
              : isExpired
                  ? Colors.red.shade400
                  : Colors.blue.shade400,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isCompleted
                    ? Colors.green.shade800.withOpacity(0.7)
                    : isExpired
                        ? Colors.red.shade800.withOpacity(0.7)
                        : Colors.blue.shade800.withOpacity(0.7),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getAchievementIcon(achievement.icon),
                color: isCompleted
                    ? Colors.amber
                    : isExpired
                        ? Colors.white54
                        : Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: TextStyle(
                      color: isExpired ? Colors.white54 : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      decoration: isExpired ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    achievement.description,
                    style: TextStyle(
                      color: (isExpired ? Colors.white54 : Colors.white)
                          .withOpacity(0.8),
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: achievement.progress,
                    backgroundColor: Colors.grey.shade800,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isCompleted
                          ? Colors.green
                          : isExpired
                              ? Colors.red
                              : Colors.blue,
                    ),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${achievement.currentValue.clamp(0, achievement.targetValue)} / ${achievement.targetValue}',
                        style: TextStyle(
                          color: (isExpired ? Colors.white54 : Colors.white)
                              .withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                      if (isCompleted)
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 16,
                        )
                      else if (isExpired)
                        const Icon(
                          Icons.access_time,
                          color: Colors.red,
                          size: 16,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.shade800.withOpacity(0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.diamond, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '${achievement.rewardGems}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Colors.white30,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              await achievementManager.refreshAchievements();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('تحديث'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getAchievementIcon(String iconName) {
    switch (iconName) {
      case 'star':
        return Icons.star;
      case 'target':
        return Icons.track_changes;
      case 'bolt':
        return Icons.bolt;
      case 'shield':
        return Icons.shield;
      case 'sword':
        return Icons.sports_martial_arts;
      case 'clock':
        return Icons.access_time;
      case 'trophy':
        return Icons.emoji_events;
      case 'crown':
        return Icons.workspace_premium;
      default:
        return Icons.emoji_events;
    }
  }
}
