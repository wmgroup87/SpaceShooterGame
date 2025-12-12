import 'dart:async';
import 'dart:convert';
import '../models/player_model.dart';
import 'dart:math' as math;
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/models/achievement_model.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:space_shooter_game/models/achievement_template.dart';

class FirebaseUpdateManager extends GetxController {
  late final FirebaseRemoteConfig _remoteConfig;

  // متغيرات الأحداث الخاصة
  final RxBool _isChristmasEventActive = false.obs;
  final RxBool _isDoubleXpWeekendActive = false.obs;
  final RxBool _isNewBossAvailable = false.obs;

  // متغيرات إعدادات اللعبة
  final RxDouble _enemySpawnRate = 1.0.obs;
  final RxDouble _gemDropRate = 0.05.obs;
  final RxDouble _scoreMultiplier = 1.0.obs;
  final RxDouble _powerUpSpawnRate = 30.0.obs;

  // متغيرات التحديث والصيانة
  final RxBool _forceUpdate = false.obs;
  final RxString _latestVersion = '1.0.0'.obs;
  final RxString _currentVersion = '1.0.0'.obs;
  final RxString _updateMessage = ''.obs;
  final RxBool _maintenanceMode = false.obs;
  final RxString _maintenanceMessage = ''.obs;
  final RxBool _isUpdateAvailable = false.obs;
  final RxBool _isForceUpdate = false.obs;

  // متغيرات إضافية للعبة
  final RxDouble _missileDamageMultiplier = 1.0.obs;
  final RxDouble _bossHealthMultiplier = 1.0.obs;
  final RxInt _dailyRewardGems = 10.obs;
  final RxDouble _adRewardMultiplier = 1.0.obs;
  final RxBool _dailyRewardAdEnabled = true.obs;

  // قائمة المركبات المتاحة
  final RxList<ShipModel> _availableShips = <ShipModel>[].obs;

  // متغيرات المهام والإنجازات
  final RxList<Achievement> _dailyAchievementTemplates = <Achievement>[].obs;
  final RxList<Achievement> _weeklyAchievementTemplates = <Achievement>[].obs;
  final RxBool _achievementsLoaded = false.obs;
  final RxBool _isLoading = false.obs;
  final RxBool isInitialized = false.obs;

  // متغيرات المتجر
  final RxMap<String, dynamic> _shopConfig = <String, dynamic>{}.obs;

  // Getters للأحداث
  bool get isChristmasEventActive => _isChristmasEventActive.value;
  bool get isDoubleXpWeekendActive => _isDoubleXpWeekendActive.value;
  bool get isNewBossAvailable => _isNewBossAvailable.value;

  // Getters لإعدادات اللعبة
  double get enemySpawnRate => _enemySpawnRate.value;
  double get gemDropRate => _gemDropRate.value;
  double get scoreMultiplier => _scoreMultiplier.value;
  double get powerUpSpawnRate => _powerUpSpawnRate.value;

  // Getters للتحديث والصيانة
  RxBool get forceUpdate => _forceUpdate;
  RxString get latestVersion => _latestVersion;
  RxString get currentVersion => _currentVersion;
  RxString get updateMessage => _updateMessage;
  RxBool get maintenanceMode => _maintenanceMode;
  RxString get maintenanceMessage => _maintenanceMessage;
  RxBool get isUpdateAvailable => _isUpdateAvailable;
  RxBool get isForceUpdate => _isForceUpdate;

  // Getters إضافية
  double get missileDamageMultiplier => _missileDamageMultiplier.value;
  double get bossHealthMultiplier => _bossHealthMultiplier.value;
  int get dailyRewardGems => _dailyRewardGems.value;
  double get adRewardMultiplier => _adRewardMultiplier.value;
  RxBool get dailyRewardAdEnabled => _dailyRewardAdEnabled;

  // Getter للمركبات المتاحة
  List<ShipModel> get availableShips => _availableShips;

  // Getters للمهام
  List<Achievement> get dailyAchievementTemplates => _dailyAchievementTemplates;
  List<Achievement> get weeklyAchievementTemplates =>
      _weeklyAchievementTemplates;
  bool get achievementsLoaded => _achievementsLoaded.value;
  bool get isLoading => _isLoading.value;

  @override
  void onInit() {
    super.onInit();
    _initializeRemoteConfig();
    _getCurrentVersion();
  }

  Future<void> _getCurrentVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _currentVersion.value = packageInfo.version;
    } catch (e) {
      debugPrint('خطأ في الحصول على إصدار التطبيق: $e');
      _currentVersion.value = '1.0.0';
    }
  }

  Future<void> _initializeRemoteConfig() async {
    try {
      _isLoading.value = true;
      debugPrint('🔄 تهيئة Firebase Remote Config...');

      _remoteConfig = FirebaseRemoteConfig.instance;

      await _remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(minutes: 1),
        minimumFetchInterval: const Duration(hours: 1),
      ));

      await _setDefaultValues();
      await _fetchAndActivate();
      _updateLocalValues();

      debugPrint('✅ تم تهيئة Remote Config بنجاح');

      await debugRemoteConfig(); // للتحقق من البيانات
    } catch (e) {
      debugPrint('❌ خطأ في تهيئة Remote Config: $e');
      _useDefaultValues();
    } finally {
      _isLoading.value = false;
      isInitialized.value = true;
    }
  }

  Future<void> _setDefaultValues() async {
    final defaults = {
      // إعدادات الأحداث
      'christmas_event_active': false,
      'double_xp_weekend_active': false,
      'new_boss_available': false,

      // إعدادات اللعبة
      'enemy_spawn_rate': 1.0,
      'gem_drop_rate': 0.05,
      'score_multiplier': 1.0,
      'power_up_spawn_rate': 30.0,
      'missile_damage_multiplier': 1.0,
      'boss_health_multiplier': 1.0,
      'daily_reward_gems': 10,
      'ad_reward_multiplier': 1.0,
      'daily_reward_ad_enabled': true,
      'available_ships': _getDefaultShipsJson(),

      // إعدادات التحديث والصيانة
      'force_update': false,
      'latest_version': '1.0.0',
      'update_message': 'تحديث جديد متوفر يحتوي على تحسينات ومميزات جديدة',
      'maintenance_mode': false,
      'maintenance_message': 'الخادم تحت الصيانة. يرجى المحاولة لاحقاً.',

      // قوالب المهام اليومية
      'daily_achievements': jsonEncode([
        {
          'id': 'daily_kill_10_enemies',
          'title': 'تدمير 10 أعداء',
          'description': 'اقتل 10 أعداء في جلسة واحدة',
          'type': 'daily',
          'targetValue': 10,
          'rewardGems': 5,
          'icon': 'sword',
          'dayOfWeek': 0,
          'isActive': true,
        },
        {
          'id': 'daily_score_1000',
          'title': 'تسجيل 1000 نقطة',
          'description': 'احرز 1000 نقطة في جلسة واحدة',
          'type': 'daily',
          'targetValue': 1000,
          'rewardGems': 15,
          'icon': 'star',
          'dayOfWeek': 0,
          'isActive': true,
        },
      ]),

      // قوالب المهام الأسبوعية
      'weekly_achievements': jsonEncode([
        {
          'id': 'weekly_kill_100_enemies',
          'title': 'تدمير 100 عدو',
          'description': 'اقتل 100 عدو خلال الأسبوع',
          'type': 'weekly',
          'targetValue': 100,
          'rewardGems': 50,
          'icon': 'sword',
          'dayOfWeek': 0,
          'isActive': true,
        },
      ]),

      // إعدادات المتجر
      'shop_config': jsonEncode({
        'gem_packages': [
          {'gems': 100, 'price': 0.99},
          {'gems': 500, 'price': 4.99},
        ],
        'missile_prices': {
          'guided_missile': 50,
          'normal_missile': 30,
          'missile_arc': 70,
        },
        'special_offers': [],
      }),
    };

    await _remoteConfig.setDefaults(defaults);
  }

  Future<void> _fetchAndActivate() async {
    try {
      debugPrint('🔄 جلب القيم من Remote Config...');
      final fetchSuccess = await _remoteConfig.fetchAndActivate();
      if (fetchSuccess) {
        debugPrint('✅ تم جلب وتفعيل القيم بنجاح');
      } else {
        debugPrint('⚠️ لم يتم تحديث القيم (ربما لا توجد تغييرات)');
      }
    } catch (e) {
      debugPrint('❌ خطأ في جلب القيم: $e');
    }
  }

  void _updateLocalValues() {
    try {
      // تحديث إعدادات الأحداث
      _isChristmasEventActive.value =
          _remoteConfig.getBool('christmas_event_active');
      _isDoubleXpWeekendActive.value =
          _remoteConfig.getBool('double_xp_weekend_active');
      _isNewBossAvailable.value = _remoteConfig.getBool('new_boss_available');

      // تحديث إعدادات اللعبة
      _enemySpawnRate.value = _remoteConfig.getDouble('enemy_spawn_rate');
      _gemDropRate.value = _remoteConfig.getDouble('gem_drop_rate');
      _scoreMultiplier.value = _remoteConfig.getDouble('score_multiplier');
      _powerUpSpawnRate.value = _remoteConfig.getDouble('power_up_spawn_rate');
      _missileDamageMultiplier.value =
          _remoteConfig.getDouble('missile_damage_multiplier');
      _bossHealthMultiplier.value =
          _remoteConfig.getDouble('boss_health_multiplier');
      _dailyRewardGems.value = _remoteConfig.getInt('daily_reward_gems');
      _adRewardMultiplier.value =
          _remoteConfig.getDouble('ad_reward_multiplier');
      _dailyRewardAdEnabled.value =
          _remoteConfig.getBool('daily_reward_ad_enabled');

      // تحديث قائمة المركبات المتاحة
      try {
        final shipsJson = _remoteConfig.getString('available_ships');
        List<ShipModel> parsedShips = [];

        if (shipsJson.isNotEmpty) {
          try {
            final List<dynamic> decodedShips = jsonDecode(shipsJson);
            if (decodedShips.isNotEmpty) {
              parsedShips = decodedShips
                  .map((shipJson) => ShipModel.fromJson(shipJson))
                  .toList();
            }
          } catch (e) {
            debugPrint('Error parsing available_ships from Remote Config: $e');
          }
        }

        // إذا فشل التحليل أو كانت القائمة فارغة، استخدم القائمة الافتراضية
        if (parsedShips.isEmpty) {
          try {
            final List<dynamic> defaultDecoded =
                jsonDecode(_getDefaultShipsJson());
            parsedShips = defaultDecoded
                .map((shipJson) => ShipModel.fromJson(shipJson))
                .toList();
          } catch (e) {
            debugPrint('Error parsing default ships: $e');
          }
        }

        _availableShips.value = parsedShips;
      } catch (e) {
        debugPrint('خطأ في تحليل قائمة المركبات: $e');
      }

      // تحديث إعدادات التحديث والصيانة
      _forceUpdate.value = _remoteConfig.getBool('force_update');
      _latestVersion.value = _remoteConfig.getString('latest_version');
      _updateMessage.value = _remoteConfig.getString('update_message');
      _maintenanceMode.value = _remoteConfig.getBool('maintenance_mode');
      _maintenanceMessage.value =
          _remoteConfig.getString('maintenance_message');

      // فحص التحديثات
      _checkForUpdates();

      // تحديث قوالب المهام
      _updateAchievementTemplates();

      // تحديث إعدادات المتجر
      _updateShopConfig();

      debugPrint('✅ تم تحديث جميع القيم المحلية');
    } catch (e) {
      debugPrint('❌ خطأ في تحديث القيم المحلية: $e');
    }
  }

  void _checkForUpdates() {
    try {
      final current = _currentVersion.value;
      final latest = _latestVersion.value;

      _isUpdateAvailable.value = _compareVersions(current, latest) < 0;
      _isForceUpdate.value = _forceUpdate.value && _isUpdateAvailable.value;

      debugPrint(
          'فحص التحديثات: الحالي=$current، الأحدث=$latest، متوفر=${_isUpdateAvailable.value}');
    } catch (e) {
      debugPrint('خطأ في فحص التحديثات: $e');
    }
  }

  int _compareVersions(String version1, String version2) {
    try {
      List<int> v1 = version1.split('.').map(int.parse).toList();
      List<int> v2 = version2.split('.').map(int.parse).toList();

      for (int i = 0; i < 3; i++) {
        if (i >= v1.length) v1.add(0);
        if (i >= v2.length) v2.add(0);

        if (v1[i] < v2[i]) return -1;
        if (v1[i] > v2[i]) return 1;
      }
      return 0;
    } catch (e) {
      debugPrint('خطأ في مقارنة الإصدارات: $e');
      return 0;
    }
  }

  void _updateAchievementTemplates() {
    try {
      // تحميل المهام اليومية
      final dailyJson = _remoteConfig.getString('daily_achievements');
      if (dailyJson.isNotEmpty) {
        final List<dynamic> dailyList = jsonDecode(dailyJson);
        _dailyAchievementTemplates.value = dailyList
            .map((json) => Achievement.fromMap(json))
            .where((achievement) => achievement.isActive)
            .toList();
      }

      // تحميل المهام الأسبوعية
      final weeklyJson = _remoteConfig.getString('weekly_achievements');
      if (weeklyJson.isNotEmpty) {
        final List<dynamic> weeklyList = jsonDecode(weeklyJson);
        _weeklyAchievementTemplates.value = weeklyList
            .map((json) => Achievement.fromMap(json))
            .where((achievement) => achievement.isActive)
            .toList();
      }

      _achievementsLoaded.value = true;
      debugPrint(
          '✅ تم تحميل ${_dailyAchievementTemplates.length} مهام يومية و ${_weeklyAchievementTemplates.length} مهام أسبوعية');
    } catch (e) {
      debugPrint('❌ خطأ في تحميل قوالب المهام: $e');
      _loadDefaultAchievements();
    }
  }

  void _updateShopConfig() {
    try {
      final shopJson = _remoteConfig.getString('shop_config');
      if (shopJson.isNotEmpty) {
        _shopConfig.value = jsonDecode(shopJson);
        debugPrint('✅ تم تحميل إعدادات المتجر');
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل إعدادات المتجر: $e');
    }
  }

  void _loadDefaultAchievements() {
    debugPrint('📁 تحميل المهام الافتراضية...');
    // يمكن تحميل المهام من الملفات المحلية هنا إذا لزم الأمر
  }

  void _useDefaultValues() {
    debugPrint('⚠️ استخدام القيم الافتراضية');
    // تعيين القيم الافتراضية في حالة فشل Remote Config
    _isChristmasEventActive.value = false;
    _isDoubleXpWeekendActive.value = false;
    _isNewBossAvailable.value = false;
    _enemySpawnRate.value = 1.0;
    _gemDropRate.value = 0.05;
    _scoreMultiplier.value = 1.0;
    _powerUpSpawnRate.value = 30.0;
    _missileDamageMultiplier.value = 1.0;
    _bossHealthMultiplier.value = 1.0;
    _dailyRewardGems.value = 10;
    _adRewardMultiplier.value = 1.0;
  }

  // ==================== الدوال العامة ====================

  Future<void> reloadAllConfigs() async {
    try {
      _isLoading.value = true;
      debugPrint('🔄 إعادة تحميل جميع الإعدادات...');

      await _fetchAndActivate();
      _updateLocalValues();

      debugPrint('✅ تم إعادة تحميل جميع الإعدادات بنجاح');

      Get.snackbar(
        'تم التحديث',
        'تم إعادة تحميل جميع الإعدادات بنجاح',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      debugPrint('❌ خطأ في إعادة التحميل: $e');
      Get.snackbar(
        'خطأ',
        'فشل في إعادة تحميل الإعدادات',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> checkForUpdatesManually() async {
    try {
      debugPrint('🔍 فحص التحديثات يدوياً...');
      await _fetchAndActivate();
      _updateLocalValues();

      if (_isUpdateAvailable.value) {
        Get.snackbar(
          'تحديث متوفر',
          'يوجد تحديث جديد للتطبيق',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
      } else {
        Get.snackbar(
          'لا توجد تحديثات',
          'التطبيق محدث إلى أحدث إصدار',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      debugPrint('❌ خطأ في فحص التحديثات: $e');
    }
  }

  // ==================== دوال الأحداث ====================

  bool hasActiveChristmasOffer() {
    return _isChristmasEventActive.value;
  }

  // ==================== دوال المتجر ====================

  int getMissilePrice(String missileId) {
    try {
      final missilePrices =
          _shopConfig['missile_prices'] as Map<String, dynamic>?;
      return missilePrices?[missileId] ?? 50; // قيمة افتراضية
    } catch (e) {
      debugPrint('خطأ في الحصول على سعر الصاروخ: $e');
      return 50;
    }
  }

  List<Map<String, dynamic>> getSpecialOffers() {
    try {
      final offers = _shopConfig['special_offers'] as List<dynamic>?;
      return offers?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      debugPrint('خطأ في الحصول على العروض الخاصة: $e');
      return [];
    }
  }

  List<Map<String, dynamic>> getGemPackages() {
    try {
      final packages = _shopConfig['gem_packages'] as List<dynamic>?;
      return packages?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      debugPrint('خطأ في الحصول على حزم الجواهر: $e');
      return [];
    }
  }

  // ==================== دوال اللعبة ====================

  double getMissileDamageMultiplier() {
    return _missileDamageMultiplier.value;
  }

  double getBossHealthMultiplier() {
    return _bossHealthMultiplier.value;
  }

  int getDailyRewardGems() {
    return _dailyRewardGems.value;
  }

  double getAdRewardMultiplier() {
    return _adRewardMultiplier.value;
  }

  // ==================== دوال التحديث ====================

  bool shouldForceUpdate(String currentVersion) {
    if (!_forceUpdate.value) return false;
    return _compareVersions(currentVersion, _latestVersion.value) < 0;
  }

  bool hasUpdateAvailable() {
    return _isUpdateAvailable.value;
  }

  // ==================== دوال الصيانة ====================

  bool isMaintenanceModeActive() {
    return _maintenanceMode.value;
  }

  String getMaintenanceMessage() {
    return _maintenanceMessage.value;
  }

  // ==================== دوال المهام ====================

  Achievement? getAchievementTemplate(String achievementId) {
    // البحث في المهام اليومية
    for (final achievement in _dailyAchievementTemplates) {
      if (achievement.id == achievementId) {
        return achievement;
      }
    }

    // البحث في المهام الأسبوعية
    for (final achievement in _weeklyAchievementTemplates) {
      if (achievement.id == achievementId) {
        return achievement;
      }
    }

    return null;
  }

  // ==================== دوال مساعدة للتطوير ====================

  void simulateMaintenanceMode() {
    _maintenanceMode.value = true;
    _maintenanceMessage.value = 'وضع الصيانة التجريبي مفعل';
    debugPrint('🔧 تم تفعيل وضع الصيانة التجريبي');
  }

  void simulateForceUpdate() {
    _isUpdateAvailable.value = true;
    _isForceUpdate.value = true;
    _latestVersion.value = '2.0.0';
    _updateMessage.value = 'تحديث إجباري مطلوب للمتابعة';
    debugPrint('🔄 تم تفعيل التحديث الإجباري التجريبي');
  }

  void simulateChristmasEvent() {
    _isChristmasEventActive.value = true;
    debugPrint('🎄 تم تفعيل حدث الكريسماس التجريبي');
  }

  void resetAllSimulations() {
    _maintenanceMode.value = false;
    _isUpdateAvailable.value = false;
    _isForceUpdate.value = false;
    _isChristmasEventActive.value = false;
    _isDoubleXpWeekendActive.value = false;
    _isNewBossAvailable.value = false;
    debugPrint('🔄 تم إعادة تعيين جميع المحاكيات');
  }

  // ==================== معلومات التطبيق ====================

  String getCurrentVersion() {
    return _currentVersion.value;
  }

  String getLatestVersion() {
    return _latestVersion.value;
  }

  String getUpdateMessage() {
    return _updateMessage.value;
  }

  // ==================== إحصائيات Remote Config ====================

  Map<String, dynamic> getConfigStats() {
    return {
      'last_fetch_time': _remoteConfig.lastFetchTime.toIso8601String(),
      'last_fetch_status': _remoteConfig.lastFetchStatus.toString(),
      'achievements_loaded': _achievementsLoaded.value,
      'daily_achievements_count': _dailyAchievementTemplates.length,
      'weekly_achievements_count': _weeklyAchievementTemplates.length,
      'maintenance_mode': _maintenanceMode.value,
      'christmas_event': _isChristmasEventActive.value,
      'double_xp_weekend': _isDoubleXpWeekendActive.value,
      'new_boss_available': _isNewBossAvailable.value,
    };
  }

  // ==================== تنظيف الموارد ====================

  @override
  void onClose() {
    debugPrint('🧹 تنظيف موارد FirebaseUpdateManager');
    super.onClose();
  }

  // ==================== دوال الحصول على القيم ====================

  double getEnemySpawnRate() {
    return _enemySpawnRate.value;
  }

  double getGemDropRate() {
    return _gemDropRate.value;
  }

  double getScoreMultiplier() {
    return _scoreMultiplier.value;
  }

  double getPowerUpSpawnRate() {
    return _powerUpSpawnRate.value;
  }

  // ==================== دالة تحديث الإعدادات ====================

  Future<void> refreshConfig() async {
    try {
      debugPrint('🔄 تحديث إعدادات Remote Config...');
      await _fetchAndActivate();
      _updateLocalValues();
      debugPrint('✅ تم تحديث الإعدادات بنجاح');
    } catch (e) {
      debugPrint('❌ خطأ في تحديث الإعدادات: $e');
    }
  }

  // ==================== قوالب المهام ====================

  List<AchievementTemplate> getDailyAchievementTemplates() {
    try {
      // قراءة المهام اليومية من Remote Config
      final dailyJson = _remoteConfig.getString('daily_achievements');

      if (dailyJson.isNotEmpty) {
        debugPrint('✅ قراءة المهام اليومية من Remote Config: $dailyJson');

        final List<dynamic> dailyList = jsonDecode(dailyJson);

        return dailyList
            .where((json) => json['isActive'] == true)
            .map((json) => AchievementTemplate(
                  id: json['id'] ?? '',
                  title: json['title'] ?? '',
                  description: json['description'] ?? '',
                  targetValue: json['targetValue'] ?? 1,
                  rewardGems: json['rewardGems'] ?? 10,
                  icon: json['icon'] ?? 'star',
                ))
            .toList();
      } else {
        debugPrint('⚠️ لا توجد بيانات في daily_achievements من Remote Config');
      }
    } catch (e) {
      debugPrint('❌ خطأ في قراءة المهام اليومية من Remote Config: $e');
    }

    // القيم الافتراضية في حالة الفشل
    debugPrint('🔄 استخدام القيم الافتراضية للمهام اليومية');
    return [
      AchievementTemplate(
        id: 'daily_kill_15_enemies',
        title: 'تدمير 15 أعداء',
        description: 'اقتل 15 أعداء في جلسة واحدة',
        targetValue: 15,
        rewardGems: 5,
        icon: 'sword',
      ),
      AchievementTemplate(
        id: 'daily_score_1000',
        title: 'تسجيل 1000 نقطة',
        description: 'احرز 1000 نقطة في جلسة واحدة',
        targetValue: 1000,
        rewardGems: 15,
        icon: 'star',
      ),
      AchievementTemplate(
        id: 'daily_collect_5_gems',
        title: 'جمع 5 جواهر',
        description: 'اجمع 5 جواهر خلال اليوم',
        targetValue: 5,
        rewardGems: 10,
        icon: 'diamond',
      ),
      AchievementTemplate(
        id: 'daily_survival_60',
        title: 'البقاء دقيقة',
        description: 'ابق على قيد الحياة لمدة 60 ثانية',
        targetValue: 60,
        rewardGems: 8,
        icon: 'shield',
      ),
      AchievementTemplate(
        id: 'daily_use_5_missiles',
        title: 'استخدام 5 صواريخ',
        description: 'استخدم 5 صواريخ في جلسة واحدة',
        targetValue: 3,
        rewardGems: 12,
        icon: 'bolt',
      ),
    ];
  }

  List<AchievementTemplate> getWeeklyAchievementTemplates() {
    try {
      // قراءة المهام الأسبوعية من Remote Config
      final weeklyJson = _remoteConfig.getString('weekly_achievements');

      if (weeklyJson.isNotEmpty) {
        debugPrint('✅ قراءة المهام الأسبوعية من Remote Config: $weeklyJson');

        final List<dynamic> weeklyList = jsonDecode(weeklyJson);

        return weeklyList
            .where((json) => json['isActive'] == true)
            .map((json) => AchievementTemplate(
                  id: json['id'] ?? '',
                  title: json['title'] ?? '',
                  description: json['description'] ?? '',
                  targetValue: json['targetValue'] ?? 1,
                  rewardGems: json['rewardGems'] ?? 10,
                  icon: json['icon'] ?? 'star',
                ))
            .toList();
      } else {
        debugPrint('⚠️ لا توجد بيانات في weekly_achievements من Remote Config');
      }
    } catch (e) {
      debugPrint('❌ خطأ في قراءة المهام الأسبوعية من Remote Config: $e');
    }

    // القيم الافتراضية للمهام الأسبوعية
    debugPrint('🔄 استخدام القيم الافتراضية للمهام الأسبوعية');
    return [
      AchievementTemplate(
        id: 'weekly_kill_100_enemies',
        title: 'تدمير 100 عدو',
        description: 'اقتل 100 عدو خلال الأسبوع',
        targetValue: 100,
        rewardGems: 50,
        icon: 'sword',
      ),
      AchievementTemplate(
        id: 'weekly_score_10000',
        title: 'تسجيل 10000 نقطة',
        description: 'احرز 10000 نقطة خلال الأسبوع',
        targetValue: 10000,
        rewardGems: 60,
        icon: 'star',
      ),
      AchievementTemplate(
        id: 'weekly_collect_50_gems',
        title: 'جمع 50 جوهرة',
        description: 'اجمع 50 جوهرة خلال الأسبوع',
        targetValue: 50,
        rewardGems: 40,
        icon: 'diamond',
      ),
      AchievementTemplate(
        id: 'weekly_play_1_hour',
        title: 'ساعة لعب',
        description: 'العب لمدة ساعة خلال الأسبوع',
        targetValue: 3600,
        rewardGems: 30,
        icon: 'shield',
      ),
    ];
  }

  // أضف هذه الدالة للتحقق من حالة Remote Config:
  Future<void> debugRemoteConfig() async {
    try {
      debugPrint('🔍 فحص Remote Config...');
      debugPrint('Remote Config activated: ${_remoteConfig.lastFetchStatus}');
      debugPrint('Remote Config fetch time: ${_remoteConfig.lastFetchTime}');

      // طباعة جميع المفاتيح المتاحة
      final keys = _remoteConfig.getAll().keys;
      debugPrint('Available keys: $keys');

      // فحص المهام اليومية
      final dailyData = _remoteConfig.getString('daily_achievements');
      debugPrint('Daily achievements data length: ${dailyData.length}');
      if (dailyData.isNotEmpty) {
        debugPrint(
            'Daily achievements preview: ${dailyData.substring(0, math.min(100, dailyData.length))}...');
      }

      // فحص المهام الأسبوعية
      final weeklyData = _remoteConfig.getString('weekly_achievements');
      debugPrint('Weekly achievements data length: ${weeklyData.length}');
      if (weeklyData.isNotEmpty) {
        debugPrint(
            'Weekly achievements preview: ${weeklyData.substring(0, math.min(100, weeklyData.length))}...');
      }
    } catch (e) {
      debugPrint('❌ خطأ في فحص Remote Config: $e');
    }
  }

  String _getDefaultShipsJson() {
    final defaultShips = [
      ShipModel(
        id: 'ship1',
        name: 'المركبة الأساسية',
        imagePath: 'ship1.png',
        price: 0,
        priceUSD: 0,
        health: 100,
        speed: 1.0,
        bulletDamage: 10,
        fireRate: 1.0,
        description: 'المركبة الافتراضية للاعب',
        isUnlocked: true,
        isEquipped: true,
      ),
      ShipModel(
        id: 'ship2',
        name: 'السريعة',
        imagePath: 'ship2.png',
        price: 200,
        priceUSD: 1.99,
        health: 80,
        speed: 1.5,
        bulletDamage: 8,
        fireRate: 1.2,
        description: 'مركبة سريعة ورشيقة',
      ),
      ShipModel(
        id: 'ship3',
        name: 'المدرعة',
        imagePath: 'ship3.png',
        price: 350,
        priceUSD: 2.99,
        health: 150,
        speed: 0.8,
        bulletDamage: 12,
        fireRate: 0.9,
        description: 'درع قوي وقوة تحمل عالية',
      ),
      ShipModel(
        id: 'ship4',
        name: 'الشبح',
        imagePath: 'ship4.png',
        price: 500,
        priceUSD: 4.99,
        health: 90,
        speed: 1.2,
        bulletDamage: 15,
        fireRate: 1.1,
        description: 'تطلق أربع طلقات',
      ),
      ShipModel(
        id: 'ship5',
        name: 'الفضائي',
        imagePath: 'ship5.png',
        price: 750,
        priceUSD: 7.99,
        health: 120,
        speed: 1.1,
        bulletDamage: 10,
        fireRate: 1.8,
        description: 'تكنولوجيا فضائية متقدمة',
      ),
      ShipModel(
        id: 'ship6',
        name: 'المدمر',
        imagePath: 'ship6.png',
        price: 1000,
        priceUSD: 9.99,
        health: 250,
        speed: 0.9,
        bulletDamage: 20,
        fireRate: 0.8,
        description: 'قوة تدميرية هائلة',
      ),
      ShipModel(
        id: 'ship7',
        name: 'الأسطورة',
        imagePath: 'ship7.png',
        price: 2000,
        priceUSD: 19.99,
        health: 180,
        speed: 1.3,
        bulletDamage: 18,
        fireRate: 1.5,
        description: 'أفضل مركبة في اللعبة',
      ),
      ShipModel(
        id: 'ship8',
        name: 'المركبة الفائقة',
        imagePath: 'ship8.png',
        price: 3000,
        priceUSD: 29.99,
        health: 220,
        speed: 1.4,
        bulletDamage: 25,
        fireRate: 1.7,
        description: 'مركبة متطورة مع قدرات قنابل وصواريخ متقدمة',
      ),
    ];
    return jsonEncode(defaultShips.map((ship) => ship.toJson()).toList());
  }
}
