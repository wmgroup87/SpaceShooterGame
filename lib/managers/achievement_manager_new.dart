import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import 'package:space_shooter_game/managers/game_manager.dart';
import 'package:space_shooter_game/models/achievement_model.dart';

class AchievementManager extends GetxController {
  late final FirebaseUpdateManager _firebaseManager;

  final RxList<Achievement> _dailyAchievements = <Achievement>[].obs;
  final RxList<Achievement> _weeklyAchievements = <Achievement>[].obs;

  final RxBool isLoading = false.obs;

  // Timer للتحديث التلقائي
  Timer? _refreshTimer;
  Timer? _timeUpdateTimer;

  // متغيرات الوقت المتبقي
  final RxString dailyTimeRemaining = ''.obs;
  final RxString weeklyTimeRemaining = ''.obs;

  List<Achievement> get dailyAchievements => _dailyAchievements;
  List<Achievement> get weeklyAchievements => _weeklyAchievements;

  @override
  void onInit() {
    super.onInit();
    _firebaseManager = Get.find<FirebaseUpdateManager>();
    _initializeAchievements();

    _startTimers();
  }

  Future<void> _initializeAchievements() async {
    try {
      isLoading.value = true;

      // Save current progress before regenerating achievements
      final Map<String, Achievement> currentDailyProgress = {};
      final Map<String, Achievement> currentWeeklyProgress = {};

      // Extract current progress from existing achievements
      for (final achievement in _dailyAchievements) {
        final baseId = achievement.id;
        currentDailyProgress[baseId] = achievement;
        debugPrint(
            '🔍 Daily progress saved: $baseId = ${achievement.currentValue}/${achievement.targetValue}');
      }

      for (final achievement in _weeklyAchievements) {
        final baseId = achievement.id;
        currentWeeklyProgress[baseId] = achievement;
        debugPrint(
            '🔍 Weekly progress saved: $baseId = ${achievement.currentValue}/${achievement.targetValue}');
      }

      // Generate new achievements with the saved progress
      await _generateDailyAchievements(currentDailyProgress);
      await _generateWeeklyAchievements(currentWeeklyProgress);

      // Restore any additional progress from persistent storage
      await _restoreAchievementProgress();

      _updateTimeRemaining();

      debugPrint('✅ Achievements initialized successfully');
    } catch (e) {
      debugPrint('❌ Error initializing achievements: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _startTimers() {
    // مؤقت التحديث كل دقيقة
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _checkForExpiredAchievements();
      _updateTimeRemaining();
    });

    // مؤقت تحديث الوقت كل ثانية
    _timeUpdateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTimeRemaining();
    });
  }

  void _updateTimeRemaining() {
    final now = DateTime.now();

    // حساب الوقت المتبقي لتجديد المهام اليومية (منتصف الليل)
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final dailyDiff = tomorrow.difference(now);
    dailyTimeRemaining.value = _formatDuration(dailyDiff);

    // حساب الوقت المتبقي لتجديد المهام الأسبوعية (الاثنين)
    final daysUntilMonday = (DateTime.monday - now.weekday) % 7;
    final nextMonday = DateTime(now.year, now.month, now.day + daysUntilMonday);
    final weeklyDiff = nextMonday.difference(now);
    weeklyTimeRemaining.value = _formatDuration(weeklyDiff);
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '$hoursس $minutesد';
    } else if (minutes > 0) {
      return '$minutesد $secondsث';
    } else {
      return '$secondsث';
    }
  }

  Future<void> _loadAchievements() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // تحميل المهام اليومية
      final dailyJson = prefs.getString('daily_achievements');
      if (dailyJson != null) {
        final List<dynamic> dailyList = jsonDecode(dailyJson);
        _dailyAchievements.value =
            dailyList.map((json) => Achievement.fromMap(json)).toList();
      }

      // تحميل المهام الأسبوعية
      final weeklyJson = prefs.getString('weekly_achievements');
      if (weeklyJson != null) {
        final List<dynamic> weeklyList = jsonDecode(weeklyJson);
        _weeklyAchievements.value =
            weeklyList.map((json) => Achievement.fromMap(json)).toList();
      }

      debugPrint('✅ تم تحميل المهام من التخزين المحلي');
    } catch (e) {
      debugPrint('❌ خطأ في تحميل المهام: $e');
    }
  }

  Future<void> _saveAchievements() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save daily achievements
      final dailyJson = jsonEncode(
        _dailyAchievements.map((a) => a.toMap()).toList(),
      );
      await prefs.setString('daily_achievements', dailyJson);

      // Save weekly achievements
      final weeklyJson = jsonEncode(
        _weeklyAchievements.map((a) => a.toMap()).toList(),
      );
      await prefs.setString('weekly_achievements', weeklyJson);

      // Save progress separately for better reliability
      final Map<String, int> dailyProgress = {};
      final Map<String, bool> dailyCompletion = {};

      for (final achievement in _dailyAchievements) {
        final baseId = achievement.id;
        dailyProgress[baseId] = achievement.currentValue;
        if (achievement.isCompleted) {
          dailyCompletion[baseId] = true;
        }
      }

      await prefs.setString(
          'daily_achievement_progress', jsonEncode(dailyProgress));
      await prefs.setString(
          'daily_achievement_completion', jsonEncode(dailyCompletion));

      // Save weekly progress
      final Map<String, int> weeklyProgress = {};
      final Map<String, bool> weeklyCompletion = {};

      for (final achievement in _weeklyAchievements) {
        final baseId = achievement.id;
        weeklyProgress[baseId] = achievement.currentValue;
        if (achievement.isCompleted) {
          weeklyCompletion[baseId] = true;
        }
      }

      await prefs.setString(
          'weekly_achievement_progress', jsonEncode(weeklyProgress));
      await prefs.setString(
          'weekly_achievement_completion', jsonEncode(weeklyCompletion));

      debugPrint('✅ Achievements and progress saved successfully');
    } catch (e) {
      debugPrint('❌ Error saving achievements: $e');
    }
  }

  Future<void> _generateDailyAchievements(
      [Map<String, Achievement>? previousProgress]) async {
    try {
      debugPrint('🔄 إنشاء المهام اليومية...');

      // الحصول على القوالب من FirebaseUpdateManager
      final templates = _firebaseManager.getDailyAchievementTemplates();
      debugPrint('📋 تم الحصول على ${templates.length} قالب يومي من Firebase');

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // إنشاء المهام من القوالب
      final newAchievements = <Achievement>[];

      for (final template in templates) {
        final baseId = template.id;
        final previousAchievement = previousProgress?[baseId];

        // تحديد ما إذا كان يمكن استخدام التقدم السابق (إذا كان موجودًا وغير منتهي الصلاحية)
        int startingValue = 0;
        DateTime? completedDate;
        String achievementId;

        if (previousAchievement != null) {
          startingValue = previousAchievement.currentValue;
          completedDate = previousAchievement.completedAt;
          // استخدام المعرف الأصلي للحفاظ على التتبع
          achievementId = previousAchievement.id;
          debugPrint(
              '🔄 تم العثور على تقدم سابق للمهمة ${template.id}: $startingValue/${template.targetValue}, ID: $achievementId');
        } else {
          // إنشاء معرف ثابت بدون بيانات زمنية
          achievementId = template.id;
          debugPrint('🆕 استخدام معرف ثابت للمهمة: $achievementId');
        }

        final achievement = Achievement(
          id: achievementId,
          title: template.title,
          description: template.description,
          type: 'daily',
          targetValue: template.targetValue,
          rewardGems: template.rewardGems,
          icon: template.icon,
          dayOfWeek: 0,
          currentValue: startingValue,
          completedAt: completedDate,
          createdAt: today,
          expiresAt: today.add(const Duration(days: 1)),
        );

        newAchievements.add(achievement);

        if (startingValue > 0) {
          debugPrint(
              '✅ تم إنشاء مهمة يومية مع استعادة التقدم: ${achievement.title} ($startingValue/${achievement.targetValue})');
        } else {
          debugPrint('✅ تم إنشاء مهمة يومية: ${achievement.title}');
        }
      }

      // حفظ المهام الجديدة
      _dailyAchievements.value = newAchievements;
      // حفظ في التخزين المحلي
      await _saveAchievementsToLocal();

      debugPrint('✅ تم إنشاء ${newAchievements.length} مهمة يومية جديدة');
    } catch (e) {
      debugPrint('❌ خطأ في إنشاء المهام اليومية: $e');
    }
  }

  Future<void> _generateWeeklyAchievements(
      [Map<String, Achievement>? previousProgress]) async {
    try {
      debugPrint('🔄 إنشاء المهام الأسبوعية...');

      // الحصول على القوالب من FirebaseUpdateManager
      final templates = _firebaseManager.getWeeklyAchievementTemplates();
      debugPrint(
          '📋 تم الحصول على ${templates.length} قالب أسبوعي من Firebase');

      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final weekStart =
          DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

      // إنشاء المهام من القوالب
      final newAchievements = <Achievement>[];

      for (final template in templates) {
        final baseId = template.id;
        final previousAchievement = previousProgress?[baseId];

        // تحديد ما إذا كان يمكن استخدام التقدم السابق
        String achievementId;

        if (previousAchievement != null) {
          // استخدام المعرف الأصلي للحفاظ على التتبع
          achievementId = previousAchievement.id;
          debugPrint(
              '🔄 تم العثور على تقدم سابق للمهمة الأسبوعية ${template.id}: ${previousAchievement.currentValue}/${template.targetValue}, ID: $achievementId');
        } else {
          // إنشاء معرف ثابت بدون بيانات زمنية
          achievementId = template.id;
          debugPrint('🆕 استخدام معرف ثابت للمهمة الأسبوعية: $achievementId');
        }

        // إنشاء إنجاز جديد مع استعادة التقدم السابق إذا وجد
        final achievement = Achievement(
          id: achievementId,
          title: template.title,
          description: template.description,
          type: 'weekly',
          targetValue: template.targetValue,
          rewardGems: template.rewardGems,
          icon: template.icon,
          dayOfWeek: 0,
          // استعادة التقدم السابق إذا كان الإنجاز موجودًا (بغض النظر عن تاريخ انتهاء الصلاحية)
          currentValue: previousAchievement?.currentValue ?? 0,
          // استعادة حالة الإكمال إذا كان الإنجاز مكتملاً
          completedAt: previousAchievement?.isCompleted == true
              ? previousAchievement!.completedAt
              : null,
          createdAt: weekStart,
          expiresAt: weekStart.add(const Duration(days: 7)),
        );

        newAchievements.add(achievement);

        // إظهار رسالة مختلفة إذا تم استعادة التقدم
        if (previousAchievement != null &&
            previousAchievement.currentValue > 0) {
          debugPrint(
              '✅ تم إنشاء مهمة أسبوعية مع استعادة التقدم: ${achievement.title} (${achievement.currentValue}/${achievement.targetValue})');
        } else {
          debugPrint('✅ تم إنشاء مهمة أسبوعية: ${achievement.title}');
        }
      }

      // حفظ المهام الجديدة
      _weeklyAchievements.value = newAchievements;
      // حفظ في التخزين المحلي
      await _saveAchievementsToLocal();

      // استعادة التقدم المحفوظ مسبقًا بعد إنشاء جميع المهام
      await _restoreAchievementProgress();

      debugPrint(
          '✅ تم إنشاء ${newAchievements.length} مهمة أسبوعية جديدة واستعادة التقدم');
    } catch (e) {
      debugPrint('❌ خطأ في إنشاء المهام الأسبوعية: $e');
    }
  }

  void _checkForExpiredAchievements() {
    final now = DateTime.now();
    bool hasChanges = false;

    // فحص المهام اليومية المنتهية الصلاحية
    for (int i = _dailyAchievements.length - 1; i >= 0; i--) {
      final achievement = _dailyAchievements[i];
      if (achievement.expiresAt != null &&
          achievement.expiresAt!.isBefore(now)) {
        _dailyAchievements.removeAt(i);
        hasChanges = true;
      }
    }

    // فحص المهام الأسبوعية المنتهية الصلاحية
    for (int i = _weeklyAchievements.length - 1; i >= 0; i--) {
      final achievement = _weeklyAchievements[i];
      if (achievement.expiresAt != null &&
          achievement.expiresAt!.isBefore(now)) {
        _weeklyAchievements.removeAt(i);
        hasChanges = true;
      }
    }

    if (hasChanges) {
      _saveAchievements();
      debugPrint('🧹 تم إزالة المهام المنتهية الصلاحية');
    }
  }

  // دالة لحفظ تقدم المهام بشكل مستقل
  Future<void> _saveAchievementProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save daily achievements progress
      final Map<String, dynamic> dailyProgress = {};
      final Map<String, dynamic> dailyCompletionStatus = {};

      for (final achievement in _dailyAchievements) {
        // Use full ID for better tracking
        final fullId = achievement.id;
        final baseId = achievement.id;

        // Save with full ID
        dailyProgress[fullId] = achievement.currentValue;
        dailyCompletionStatus[fullId] = achievement.isCompleted;

        // Also save with base ID for backward compatibility
        dailyProgress[baseId] = achievement.currentValue;
        dailyCompletionStatus[baseId] = achievement.isCompleted;

        debugPrint(
            '💾 Saving daily achievement progress: $fullId = ${achievement.currentValue} (completed: ${achievement.isCompleted})');
      }

      // Save weekly achievements progress
      final Map<String, dynamic> weeklyProgress = {};
      final Map<String, dynamic> weeklyCompletionStatus = {};

      for (final achievement in _weeklyAchievements) {
        // Use full ID for better tracking
        final fullId = achievement.id;
        final baseId = achievement.id;

        // Save with full ID
        weeklyProgress[fullId] = achievement.currentValue;
        weeklyCompletionStatus[fullId] = achievement.isCompleted;

        // Also save with base ID for backward compatibility
        weeklyProgress[baseId] = achievement.currentValue;
        weeklyCompletionStatus[baseId] = achievement.isCompleted;

        debugPrint(
            '💾 Saving weekly achievement progress: $fullId = ${achievement.currentValue} (completed: ${achievement.isCompleted})');
      }

      // حفظ الخرائط كـ JSON في SharedPreferences
      await prefs.setString(
          'daily_achievement_progress', jsonEncode(dailyProgress));
      await prefs.setString(
          'daily_achievement_completion', jsonEncode(dailyCompletionStatus));
      await prefs.setString(
          'weekly_achievement_progress', jsonEncode(weeklyProgress));
      await prefs.setString(
          'weekly_achievement_completion', jsonEncode(weeklyCompletionStatus));

      debugPrint('✅ تم حفظ تقدم المهام بشكل مستقل');
    } catch (e) {
      debugPrint('❌ خطأ في حفظ تقدم المهام المستقل: $e');
    }
  }

  // دالة لاسترجاع تقدم المهام المحفوظ
  Future<void> _restoreAchievementProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      bool progressRestored = false;

      // Restore daily achievements progress
      final dailyProgressJson = prefs.getString('daily_achievement_progress');
      final dailyCompletionJson =
          prefs.getString('daily_achievement_completion');

      if (dailyProgressJson != null && dailyCompletionJson != null) {
        final Map<String, dynamic> dailyProgress =
            jsonDecode(dailyProgressJson);
        final Map<String, dynamic> dailyCompletion =
            jsonDecode(dailyCompletionJson);

        debugPrint('🔄 Daily progress to restore: $dailyProgress');
        debugPrint('🔄 Daily completion to restore: $dailyCompletion');

        // Apply progress to daily achievements
        for (int i = 0; i < _dailyAchievements.length; i++) {
          final achievement = _dailyAchievements[i];
          final baseId = achievement.id;
          final fullId = achievement.id;

          // Try to find matching progress by full ID first, then by base ID
          dynamic savedValue;
          bool wasCompleted = false;

          // First try exact match with full ID
          if (dailyProgress.containsKey(fullId)) {
            savedValue = dailyProgress[fullId];
            wasCompleted = dailyCompletion[fullId] == true;
            debugPrint(
                '🔍 Found progress by full ID: $fullId = $savedValue (completed: $wasCompleted)');
          }
          // Fall back to base ID match
          else if (dailyProgress.containsKey(baseId)) {
            savedValue = dailyProgress[baseId];
            wasCompleted = dailyCompletion[baseId] == true;
            debugPrint(
                '🔍 Found progress by base ID: $baseId = $savedValue (completed: $wasCompleted)');
          }

          if (savedValue != null) {
            final int progressValue = savedValue is int
                ? savedValue
                : int.tryParse(savedValue.toString()) ?? 0;

            // Only update if we have valid progress to restore
            if (progressValue > 0 || wasCompleted) {
              // Update progress
              achievement.updateProgress(progressValue);

              // Restore completion status if it was completed
              if (wasCompleted && !achievement.isCompleted) {
                achievement.completedAt = DateTime.now();
                debugPrint(
                    '✅ Restored completion for achievement: ${achievement.title}');
              }

              _dailyAchievements[i] = achievement;
              progressRestored = true;

              debugPrint(
                  '✅ Restored daily achievement progress: ${achievement.title} ($progressValue/${achievement.targetValue}) '
                  '(Completed: $wasCompleted, ID: $fullId)');
            }
          }
        }
      }

      // Restore weekly achievements progress
      final weeklyProgressJson = prefs.getString('weekly_achievement_progress');
      final weeklyCompletionJson =
          prefs.getString('weekly_achievement_completion');

      if (weeklyProgressJson != null && weeklyCompletionJson != null) {
        final Map<String, dynamic> weeklyProgress =
            jsonDecode(weeklyProgressJson);
        final Map<String, dynamic> weeklyCompletion =
            jsonDecode(weeklyCompletionJson);

        debugPrint('🔄 Weekly progress to restore: $weeklyProgress');
        debugPrint('🔄 Weekly completion to restore: $weeklyCompletion');

        // Apply progress to weekly achievements
        for (int i = 0; i < _weeklyAchievements.length; i++) {
          final achievement = _weeklyAchievements[i];
          final baseId = achievement.id;
          final fullId = achievement.id;

          // Try to find matching progress by full ID first, then by base ID
          dynamic savedValue;
          bool wasCompleted = false;

          // First try exact match with full ID
          if (weeklyProgress.containsKey(fullId)) {
            savedValue = weeklyProgress[fullId];
            wasCompleted = weeklyCompletion[fullId] == true;
            debugPrint(
                '🔍 Found weekly progress by full ID: $fullId = $savedValue (completed: $wasCompleted)');
          }
          // Fall back to base ID match
          else if (weeklyProgress.containsKey(baseId)) {
            savedValue = weeklyProgress[baseId];
            wasCompleted = weeklyCompletion[baseId] == true;
            debugPrint(
                '🔍 Found weekly progress by base ID: $baseId = $savedValue (completed: $wasCompleted)');
          }

          if (savedValue != null) {
            final int progressValue = savedValue is int
                ? savedValue
                : int.tryParse(savedValue.toString()) ?? 0;

            // Only update if we have valid progress to restore
            if (progressValue > 0 || wasCompleted) {
              // Update progress
              achievement.updateProgress(progressValue);

              // Restore completion status if it was completed
              if (wasCompleted && !achievement.isCompleted) {
                achievement.completedAt = DateTime.now();
                debugPrint(
                    '✅ Restored completion for weekly achievement: ${achievement.title}');
              }

              _weeklyAchievements[i] = achievement;
              progressRestored = true;

              debugPrint(
                  '✅ Restored weekly achievement progress: ${achievement.title} ($progressValue/${achievement.targetValue}) '
                  '(Completed: $wasCompleted, ID: $fullId)');
            }
          }
        }
      }

      // Save changes if any progress was restored
      if (progressRestored) {
        await _saveAchievements();
        debugPrint('✅ Achievement progress restored successfully');
      } else {
        debugPrint('ℹ️ No achievement progress to restore');
      }
    } catch (e) {
      debugPrint('❌ Error restoring achievement progress: $e');
    }
  }

  Future<void> updateAchievementProgress(
      String achievementId, int increment) async {
    try {
      // البحث في المهام اليومية
      final dailyIndex =
          _dailyAchievements.indexWhere((a) => a.id == achievementId);
      if (dailyIndex != -1) {
        final achievement = _dailyAchievements[dailyIndex];
        if (!achievement.isCompleted && !achievement.isExpired) {
          final newValue = achievement.currentValue + increment;
          final wasCompleted = achievement.updateProgress(newValue);

          if (wasCompleted) {
            await _handleAchievementCompleted(achievement);
          }

          _dailyAchievements[dailyIndex] = achievement;
          await _saveAchievements();
          // حفظ التقدم بشكل مستقل أيضًا
          await _saveAchievementProgress();
          return;
        }
      }

      // البحث في المهام الأسبوعية
      final weeklyIndex =
          _weeklyAchievements.indexWhere((a) => a.id == achievementId);
      if (weeklyIndex != -1) {
        final achievement = _weeklyAchievements[weeklyIndex];
        if (!achievement.isCompleted && !achievement.isExpired) {
          final newValue = achievement.currentValue + increment;
          final wasCompleted = achievement.updateProgress(newValue);

          if (wasCompleted) {
            await _handleAchievementCompleted(achievement);
          }

          _weeklyAchievements[weeklyIndex] = achievement;
          await _saveAchievements();
          // حفظ التقدم بشكل مستقل أيضًا
          await _saveAchievementProgress();
          return;
        }
      }

      debugPrint('⚠️ لم يتم العثور على المهمة: $achievementId');
    } catch (e) {
      debugPrint('❌ خطأ في تحديث تقدم المهمة $achievementId: $e');
    }
  }

  Future<void> _handleAchievementCompleted(Achievement achievement) async {
    try {
      debugPrint('🎉 تم إكمال المهمة: ${achievement.title}');

      // إضافة الجوائز باستخدام Get.find بشكل آمن
      try {
        if (Get.isRegistered<GameManager>()) {
          final gameManager = Get.find<GameManager>();
          gameManager.addGems(achievement.rewardGems);
        } else {
          // إضافة الجوائز مباشرة للـ SharedPreferences إذا لم يكن GameManager متاحاً
          final prefs = await SharedPreferences.getInstance();
          final currentGems = prefs.getInt('gems') ?? 0;
          await prefs.setInt('gems', currentGems + achievement.rewardGems);
        }
      } catch (e) {
        debugPrint(
            '⚠️ تعذر الوصول لـ GameManager، سيتم إضافة الجوائز لاحقاً: $e');
      }

      // التحقق مما إذا كانت المهمة المكتملة يومية لتحديث المهام الأسبوعية
      final isDaily = _dailyAchievements.any((a) => a.id == achievement.id);
      if (isDaily) {
        await onDailyAchievementCompleted();
      }

      // إظهار إشعار
      Get.snackbar(
        '🎉 مهمة مكتملة!',
        '${achievement.title} - حصلت على ${achievement.rewardGems} جوهرة',
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
        snackPosition: SnackPosition.TOP,
      );
    } catch (e) {
      debugPrint('❌ خطأ في معالجة إكمال المهمة: $e');
    }
  }

  Future<void> refreshAchievements() async {
    if (isLoading.value) {
      debugPrint('ℹ️ Achievement refresh already in progress');
      return;
    }

    isLoading.value = true;
    debugPrint('🔄 Refreshing achievements...');

    try {
      // Save current progress before refreshing
      await _saveAchievements();

      // Regenerate achievements from Firebase
      await regenerateAchievementsFromFirebase();

      // Force a UI update
      _dailyAchievements.refresh();
      _weeklyAchievements.refresh();

      debugPrint('✅ Successfully refreshed achievements');
    } catch (e, stackTrace) {
      debugPrint('❌ Error refreshing achievements: $e');
      debugPrint('Stack trace: $stackTrace');

      // Try to restore from local storage if refresh fails
      try {
        await _loadAchievements();
        debugPrint('ℹ️ Restored achievements from local storage after error');
      } catch (loadError) {
        debugPrint(
            '❌ Failed to restore achievements from local storage: $loadError');
      }

      // Re-throw to allow UI to handle the error if needed
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

  // دالة للحصول على إجمالي المهام المكتملة
  int get completedDailyCount =>
      _dailyAchievements.where((a) => a.isCompleted).length;

  int get completedWeeklyCount =>
      _weeklyAchievements.where((a) => a.isCompleted).length;

  // دالة للحصول على إجمالي الجوائز المكتسبة
  int get totalDailyRewards => _dailyAchievements
      .where((a) => a.isCompleted)
      .fold(0, (sum, a) => sum + a.rewardGems);

  int get totalWeeklyRewards => _weeklyAchievements
      .where((a) => a.isCompleted)
      .fold(0, (sum, a) => sum + a.rewardGems);

  // دالة لإعادة تعيين المهام (للاختبار)
  Future<void> resetAchievements() async {
    try {
      _dailyAchievements.clear();
      _weeklyAchievements.clear();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('daily_achievements');
      await prefs.remove('weekly_achievements');

      await _generateDailyAchievements();
      await _generateWeeklyAchievements();

      debugPrint('🔄 تم إعادة تعيين جميع المهام');
    } catch (e) {
      debugPrint('❌ خطأ في إعادة تعيين المهام: $e');
    }
  }

  // دالة للحصول على مهمة محددة
  Achievement? getAchievement(String id) {
    // البحث في المهام اليومية
    try {
      return _dailyAchievements.firstWhere((a) => a.id == id);
    } catch (e) {
      // البحث في المهام الأسبوعية
      try {
        return _weeklyAchievements.firstWhere((a) => a.id == id);
      } catch (e) {
        return null;
      }
    }
  }

  // دالة لفحص إذا كانت المهمة مكتملة
  bool isAchievementCompleted(String id) {
    final achievement = getAchievement(id);
    return achievement?.isCompleted ?? false;
  }

  // دالة للحصول على تقدم مهمة محددة
  double getAchievementProgress(String id) {
    final achievement = getAchievement(id);
    return achievement?.progress ?? 0.0;
  }

  @override
  void onClose() {
    _refreshTimer?.cancel();
    _timeUpdateTimer?.cancel();
    super.onClose();
  }

  // دوال لتتبع أحداث اللعبة
  Future<void> onEnemyKilled() async {
    try {
      if (kDebugMode) {
        print('🔫 Enemy killed - updating kill achievements');
      }

      // Update all achievements that track enemy kills
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];

      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;

        // تحقق من أن الإنجاز لا يتعلق بالزعماء
        final isBossAchievement = achievement.id.contains('boss') ||
            achievement.title.contains('زعيم') ||
            achievement.title.contains('زعماء') ||
            achievement.title.toLowerCase().contains('boss');

        if (isBossAchievement) continue; // تجاهل إنجازات الزعماء هنا

        // تحقق من id أو العنوان (عربي أو إنجليزي) لإنجازات قتل الأعداء العاديين
        if (achievement.id.contains('kill') ||
            achievement.title.contains('تدمير') ||
            achievement.title.contains('اقتل') ||
            achievement.title.toLowerCase().contains('kill') ||
            achievement.title.toLowerCase().contains('destroy') ||
            achievement.title.toLowerCase().contains('enemy')) {
          if (kDebugMode) {
            print(
                '✅ Found matching achievement: ${achievement.id} (${achievement.title})');
            print(
                '   Current: ${achievement.currentValue}/${achievement.targetValue}');
          }

          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onEnemyKilled: $e');
      }
    }
  }

  Future<void> onScoreEarned(int points) async {
    try {
      if (kDebugMode) {
        print('🏆 Score earned - updating score achievements: $points');
      }

      // Update all achievements that track score
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];

      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;

        // تحقق من id أو العنوان (عربي أو إنجليزي)
        if (achievement.id.contains('score') ||
            achievement.title.contains('نقطة') ||
            achievement.title.contains('score') ||
            achievement.title.contains('نقاط')) {
          if (kDebugMode) {
            print(
                '✅ Found matching score achievement: ${achievement.id} (${achievement.title})');
            print(
                '   Current: ${achievement.currentValue}/${achievement.targetValue}');
          }

          await updateAchievementProgress(achievement.id, points);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onScoreEarned: $e');
      }
    }
  }

  Future<void> onGemCollected(int gems) async {
    try {
      if (kDebugMode) {
        print('💎 Gems collected - updating gem achievements: $gems');
      }

      // Update all achievements that track gems
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];

      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;

        // تحقق من id أو العنوان (عربي أو إنجليزي)
        if (achievement.id.contains('gem') ||
            achievement.id.contains('collect') ||
            achievement.title.contains('جوهرة') ||
            achievement.title.contains('gem') ||
            achievement.title.contains('جمع')) {
          if (kDebugMode) {
            print(
                '✅ Found matching gem achievement: ${achievement.id} (${achievement.title})');
            print(
                '   Current: ${achievement.currentValue}/${achievement.targetValue}');
          }

          await updateAchievementProgress(achievement.id, gems);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onGemCollected: $e');
      }
    }
  }

  Future<void> onPlayTimeIncreased(int seconds) async {
    try {
      if (kDebugMode) {
        print(
            '⏱️ Play time increased - updating time-based achievements: $seconds seconds');
      }

      // Update all achievements that track play time
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];

      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;

        // تحقق من id أو العنوان (عربي أو إنجليزي)
        if (achievement.id.contains('play') ||
            achievement.id.contains('time') ||
            achievement.id.contains('minute') ||
            achievement.id.contains('hour') ||
            achievement.title.contains('دقيقة') ||
            achievement.title.contains('دقائق') ||
            achievement.title.contains('ساعة') ||
            achievement.title.contains('وقت') ||
            achievement.title.contains('time') ||
            achievement.title.contains('play') ||
            achievement.title.contains('البقاء')) {
          if (kDebugMode) {
            print(
                '✅ Found matching time achievement: ${achievement.id} (${achievement.title})');
            print(
                '   Current: ${achievement.currentValue}/${achievement.targetValue}');
          }

          await updateAchievementProgress(achievement.id, seconds);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onPlayTimeIncreased: $e');
      }
    }
  }

  Future<void> onBossKilled() async {
    try {
      if (kDebugMode) {
        print('👾 Boss killed - updating boss kill achievements');
      }

      // Update all achievements that track boss kills
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];

      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;

        // تحقق من أن الإنجاز يتعلق بالزعماء فقط
        if (achievement.id.contains('boss') ||
            achievement.title.contains('زعيم') ||
            achievement.title.contains('زعماء') ||
            achievement.title.toLowerCase().contains('boss')) {
          if (kDebugMode) {
            print(
                '✅ Found matching boss achievement: ${achievement.id} (${achievement.title})');
            print(
                '   Current: ${achievement.currentValue}/${achievement.targetValue}');
          }

          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onBossKilled: $e');
      }
    }
  }

  // دوال جديدة للمهام الخاصة
  Future<void> onAdWatched() async {
    try {
      if (kDebugMode) {
        print('📺 Ad watched - updating ad achievements');
      }
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];
      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;
        if (achievement.id.contains('ad') ||
            achievement.title.contains('إعلان') ||
            achievement.title.contains('مشاهدة إعلان') ||
            achievement.title.toLowerCase().contains('ad')) {
          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onAdWatched: $e');
      }
    }
  }

  Future<void> onMissileUsed() async {
    try {
      if (kDebugMode) {
        print('🚀 Missile used - updating missile achievements');
      }
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];
      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;
        if (achievement.id.contains('missile') ||
            achievement.id.contains('use') ||
            achievement.title.contains('صاروخ') ||
            achievement.title.contains('استخدام') ||
            achievement.title.toLowerCase().contains('missile') ||
            achievement.title.toLowerCase().contains('rocket')) {
          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onMissileUsed: $e');
      }
    }
  }

  Future<void> onMainShipPurchased() async {
    try {
      if (kDebugMode) {
        print('🚀 Main ship purchased - updating ship purchase achievements');
      }
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];
      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;
        if (achievement.id.contains('main_ship') ||
            achievement.id.contains('ship') ||
            achievement.title.contains('مركبة رئيسية') ||
            achievement.title.contains('شراء مركبة') ||
            achievement.title.contains('سفينة') ||
            achievement.title.toLowerCase().contains('ship')) {
          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onMainShipPurchased: $e');
      }
    }
  }

  Future<void> onCompanionShipPurchased() async {
    try {
      if (kDebugMode) {
        print(
            '🛰️ Companion ship purchased - updating companion ship achievements');
      }
      final allAchievements = [..._dailyAchievements, ..._weeklyAchievements];
      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;
        if (achievement.id.contains('companion') ||
            achievement.title.contains('مركبة مساعدة') ||
            achievement.title.contains('شراء مركبة مساعدة') ||
            achievement.title.toLowerCase().contains('companion')) {
          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onCompanionShipPurchased: $e');
      }
    }
  }

  Future<void> onDailyAchievementCompleted() async {
    try {
      if (kDebugMode) {
        print(
            '🏅 Daily achievement completed - updating completion achievements');
      }

      // Update all achievements that track daily achievement completion
      final allAchievements =
          _weeklyAchievements; // Only weekly achievements track daily completion

      for (final achievement in allAchievements) {
        if (achievement.isCompleted) continue;

        // Check if this achievement is related to completing daily achievements
        if ((achievement.id.contains('daily') &&
                achievement.id.contains('complete')) ||
            achievement.title.contains('مهمة يومية') ||
            achievement.title.contains('daily')) {
          if (kDebugMode) {
            print(
                '✅ Found matching daily completion achievement: ${achievement.id} (${achievement.title})');
            print(
                '   Current: ${achievement.currentValue}/${achievement.targetValue}');
          }

          await updateAchievementProgress(achievement.id, 1);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onDailyAchievementCompleted: $e');
      }
    }
  }

  // دالة حفظ عامة
  Future<void> _saveAchievementsToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // حفظ المهام اليومية
      final dailyJson = _dailyAchievements.map((a) => a.toMap()).toList();
      await prefs.setString('daily_achievements', jsonEncode(dailyJson));

      // حفظ المهام الأسبوعية
      final weeklyJson = _weeklyAchievements.map((a) => a.toMap()).toList();
      await prefs.setString('weekly_achievements', jsonEncode(weeklyJson));

      debugPrint('✅ تم حفظ جميع المهام محلياً');
    } catch (e) {
      debugPrint('❌ خطأ في حفظ المهام: $e');
    }
  }

  // دالة إعادة الإنشاء
  Future<void> regenerateAchievementsFromFirebase() async {
    try {
      debugPrint('🔄 Regenerating achievements from Firebase...');

      // Save current progress before clearing
      await _saveAchievements();

      // Clear current achievements
      _dailyAchievements.clear();
      _weeklyAchievements.clear();

      // Generate new achievements - they will load progress from SharedPreferences
      await _generateDailyAchievements();
      await _generateWeeklyAchievements();

      debugPrint('✅ Successfully regenerated all achievements from Firebase');
    } catch (e) {
      debugPrint('❌ Error regenerating achievements: $e');
      rethrow; // Re-throw to allow proper error handling in refreshAchievements
    }
  }
}
