import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import 'package:velocity_x/velocity_x.dart';
import '../managers/game_manager.dart';
import '../managers/audio_manager.dart'; // إضافة استيراد مدير الصوت

class SettingsController extends GetxController {
  static SettingsController get to => Get.find();

  // إعدادات الصوت
  final RxBool soundEnabled = true.obs;
  final RxBool musicEnabled = true.obs;
  final RxDouble soundVolume = 1.0.obs;
  final RxDouble musicVolume = 0.8.obs;

  // إعدادات الجرافيك
  final RxBool highQualityGraphics = true.obs;
  final RxBool showParticleEffects = true.obs;
  final RxBool showBackgroundStars = true.obs;

  // مفاتيح التخزين
  static const String _soundEnabledKey = 'sound_enabled';
  static const String _musicEnabledKey = 'music_enabled';
  static const String _soundVolumeKey = 'sound_volume';
  static const String _musicVolumeKey = 'music_volume';
  static const String _highQualityGraphicsKey = 'high_quality_graphics';
  static const String _showParticleEffectsKey = 'show_particle_effects';
  static const String _showBackgroundStarsKey = 'show_background_stars';

  // مدير الصوت
  late AudioManager _audioManager;

  @override
  void onInit() {
    super.onInit();
    _audioManager = Get.put(AudioManager());
    loadSettings();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // تحميل إعدادات الصوت
    soundEnabled.value = prefs.getBool(_soundEnabledKey) ?? true;
    musicEnabled.value = prefs.getBool(_musicEnabledKey) ?? true;
    soundVolume.value = prefs.getDouble(_soundVolumeKey) ?? 1.0;
    musicVolume.value = prefs.getDouble(_musicVolumeKey) ?? 0.8;

    // تحميل إعدادات الجرافيك
    highQualityGraphics.value = prefs.getBool(_highQualityGraphicsKey) ?? true;
    showParticleEffects.value = prefs.getBool(_showParticleEffectsKey) ?? true;
    showBackgroundStars.value = prefs.getBool(_showBackgroundStarsKey) ?? true;

    // تطبيق الإعدادات على مدير الصوت
    _audioManager.setSoundEnabled(soundEnabled.value);
    _audioManager.setMusicEnabled(musicEnabled.value);
    _audioManager.setSoundVolume(soundVolume.value);
    _audioManager.setMusicVolume(musicVolume.value);
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // حفظ إعدادات الصوت
    await prefs.setBool(_soundEnabledKey, soundEnabled.value);
    await prefs.setBool(_musicEnabledKey, musicEnabled.value);
    await prefs.setDouble(_soundVolumeKey, soundVolume.value);
    await prefs.setDouble(_musicVolumeKey, musicVolume.value);

    // حفظ إعدادات الجرافيك
    await prefs.setBool(_highQualityGraphicsKey, highQualityGraphics.value);
    await prefs.setBool(_showParticleEffectsKey, showParticleEffects.value);
    await prefs.setBool(_showBackgroundStarsKey, showBackgroundStars.value);
  }

  void toggleSound() {
    soundEnabled.value = !soundEnabled.value;
    _audioManager.setSoundEnabled(soundEnabled.value);
    saveSettings();
  }

  void toggleMusic() {
    musicEnabled.value = !musicEnabled.value;
    _audioManager.setMusicEnabled(musicEnabled.value);
    saveSettings();
  }

  void setSoundVolume(double value) {
    soundVolume.value = value;
    _audioManager.setSoundVolume(value);
    saveSettings();
  }

  void setMusicVolume(double value) {
    musicVolume.value = value;
    _audioManager.setMusicVolume(value);
    saveSettings();
  }

  void toggleHighQualityGraphics() {
    highQualityGraphics.value = !highQualityGraphics.value;
    saveSettings();
  }

  void toggleParticleEffects() {
    showParticleEffects.value = !showParticleEffects.value;
    saveSettings();
  }

  void toggleBackgroundStars() {
    showBackgroundStars.value = !showBackgroundStars.value;
    saveSettings();
  }

  void resetSettings() {
    soundEnabled.value = true;
    musicEnabled.value = true;
    soundVolume.value = 1.0;
    musicVolume.value = 0.8;
    highQualityGraphics.value = true;
    showParticleEffects.value = true;
    showBackgroundStars.value = true;

    // تطبيق الإعدادات على مدير الصوت
    _audioManager.setSoundEnabled(true);
    _audioManager.setMusicEnabled(true);
    _audioManager.setSoundVolume(1.0);
    _audioManager.setMusicVolume(0.8);

    saveSettings();
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // تأكد من تسجيل المتحكم إذا لم يكن مسجلاً بالفعل
    if (!Get.isRegistered<SettingsController>()) {
      Get.put(SettingsController());
    }

    final settingsController = Get.find<SettingsController>();
    final gameManager = Get.find<GameManager>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        centerTitle: true,
        backgroundColor: Colors.indigo.withOpacity(0.7),
        actions: [
          Row(
            children: [
              Icon(
                Icons.system_update,
                size: 28,
              ).onTap(
                () {
                  Get.find<FirebaseUpdateManager>().checkForUpdatesManually();
                },
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  Get.defaultDialog(
                    title: 'إعادة ضبط الإعدادات',
                    content: const Text(
                        'هل تريد إعادة ضبط جميع الإعدادات إلى الوضع الافتراضي؟'),
                    textConfirm: 'نعم',
                    textCancel: 'إلغاء',
                    confirmTextColor: Colors.white,
                    cancelTextColor: Colors.white,
                    buttonColor: Colors.indigo,
                    backgroundColor: const Color(0xFF050A30),
                    titleStyle: const TextStyle(color: Colors.white),
                    middleTextStyle: const TextStyle(color: Colors.white),
                    onConfirm: () {
                      settingsController.resetSettings();
                      Get.back();
                      Get.snackbar(
                        'تم',
                        'تم إعادة ضبط الإعدادات',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: Colors.green,
                        colorText: Colors.white,
                      );
                    },
                  );
                },
              ),
            ],
          )
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF050A30),
              Color(0xFF0B0B2D),
            ],
          ),
        ),
        child: VStack([
          // قسم إعدادات الصوت
          _buildSectionHeader('إعدادات الصوت'),
          _buildSettingCard(
            child: VStack([
              // تفعيل/تعطيل الصوت
              HStack([
                const Icon(Icons.volume_up, color: Colors.white)
                    .expand(flex: 1),
                const Text(
                  'تفعيل الأصوات',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ).expand(flex: 4),
                Obx(() => Switch(
                      value: settingsController.soundEnabled.value,
                      onChanged: (value) => settingsController.toggleSound(),
                      activeColor: Colors.blue,
                    )).expand(flex: 2),
              ]),

              // مستوى صوت المؤثرات
              Obx(() => settingsController.soundEnabled.value
                  ? VStack([
                      const SizedBox(height: 8),
                      HStack([
                        const Icon(Icons.volume_down,
                                color: Colors.white70, size: 20)
                            .expand(flex: 1),
                        Slider(
                          value: settingsController.soundVolume.value,
                          onChanged: (value) =>
                              settingsController.setSoundVolume(value),
                          activeColor: Colors.blue,
                          inactiveColor: Colors.blue.withOpacity(0.3),
                        ).expand(flex: 6),
                        const Icon(Icons.volume_up,
                                color: Colors.white70, size: 20)
                            .expand(flex: 1),
                      ]),
                    ])
                  : const SizedBox.shrink()),

              const Divider(color: Colors.white24, height: 24),

              // تفعيل/تعطيل الموسيقى
              HStack([
                const Icon(Icons.music_note, color: Colors.white)
                    .expand(flex: 1),
                const Text(
                  'تفعيل الموسيقى',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ).expand(flex: 4),
                Obx(() => Switch(
                      value: settingsController.musicEnabled.value,
                      onChanged: (value) => settingsController.toggleMusic(),
                      activeColor: Colors.blue,
                    )).expand(flex: 2),
              ]),

              // مستوى صوت الموسيقى
              Obx(() => settingsController.musicEnabled.value
                  ? VStack([
                      const SizedBox(height: 8),
                      HStack([
                        const Icon(Icons.volume_down,
                                color: Colors.white70, size: 20)
                            .expand(flex: 1),
                        Slider(
                          value: settingsController.musicVolume.value,
                          onChanged: (value) =>
                              settingsController.setMusicVolume(value),
                          activeColor: Colors.blue,
                          inactiveColor: Colors.blue.withOpacity(0.3),
                        ).expand(flex: 6),
                        const Icon(Icons.volume_up,
                                color: Colors.white70, size: 20)
                            .expand(flex: 1),
                      ]),
                    ])
                  : const SizedBox.shrink()),

              // في دالة build لصفحة SettingsScreen، تعديل زر اختبار الصوت

              // زر اختبار الأصوات
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  // اختبار الأصوات
                  if (settingsController.soundEnabled.value) {
                    // استخدام مدير الصوت لتشغيل صوت الاختبار
                    Get.find<AudioManager>().playTestSound();
                    Get.snackbar(
                      'اختبار الصوت',
                      'تم تشغيل صوت الاختبار',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.blue,
                      colorText: Colors.white,
                    );
                  }
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('اختبار الصوت'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ).centered(),
            ]),
          ),

          // قسم إعدادات الجرافيك
          _buildSectionHeader('إعدادات الجرافيك'),
          _buildSettingCard(
            child: VStack([
              // جودة الجرافيك
              HStack([
                const Icon(Icons.high_quality, color: Colors.white)
                    .expand(flex: 1),
                const Text(
                  'جودة رسومات عالية',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ).expand(flex: 4),
                Obx(() => Switch(
                      value: settingsController.highQualityGraphics.value,
                      onChanged: (value) =>
                          settingsController.toggleHighQualityGraphics(),
                      activeColor: Colors.blue,
                    )).expand(flex: 2),
              ]),

              const Divider(color: Colors.white24, height: 24),

              // تأثيرات الجسيمات
              HStack([
                const Icon(Icons.blur_on, color: Colors.white).expand(flex: 1),
                const Text(
                  'تأثيرات الانفجارات',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ).expand(flex: 4),
                Obx(() => Switch(
                      value: settingsController.showParticleEffects.value,
                      onChanged: (value) =>
                          settingsController.toggleParticleEffects(),
                      activeColor: Colors.blue,
                    )).expand(flex: 2),
              ]),

              const Divider(color: Colors.white24, height: 24),

              // نجوم الخلفية
              HStack([
                const Icon(Icons.star, color: Colors.white).expand(flex: 1),
                const Text(
                  'نجوم الخلفية',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ).expand(flex: 4),
                Obx(() => Switch(
                      value: settingsController.showBackgroundStars.value,
                      onChanged: (value) =>
                          settingsController.toggleBackgroundStars(),
                      activeColor: Colors.blue,
                    )).expand(flex: 2),
              ]),
            ]),
          ),

          // معلومات اللعبة
          _buildSectionHeader('معلومات اللعبة'),
          _buildSettingCard(
            child: VStack([
              HStack([
                const Icon(Icons.info, color: Colors.white).expand(flex: 1),
                const Text(
                  'إصدار اللعبة',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ).expand(flex: 4),
                const Text(
                  'v1.0.0',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ).expand(flex: 2),
              ]),

              const Divider(color: Colors.white24, height: 24),

              // زر مسح البيانات
              ElevatedButton.icon(
                onPressed: () {
                  Get.defaultDialog(
                    title: 'مسح البيانات',
                    content: const Text(
                        'هل أنت متأكد من رغبتك في مسح جميع بيانات اللعبة؟ لا يمكن التراجع عن هذا الإجراء.'),
                    textConfirm: 'نعم',
                    textCancel: 'إلغاء',
                    confirmTextColor: Colors.white,
                    cancelTextColor: Colors.white,
                    buttonColor: Colors.red,
                    backgroundColor: const Color(0xFF050A30),
                    titleStyle: const TextStyle(color: Colors.white),
                    middleTextStyle: const TextStyle(color: Colors.white),
                    onConfirm: () {
                      gameManager.resetAllData();
                      Get.back();
                      Get.snackbar(
                        'تم',
                        'تم مسح جميع البيانات',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: Colors.red,
                        colorText: Colors.white,
                      );
                    },
                  );
                },
                icon: const Icon(Icons.delete_forever),
                label: const Text('مسح جميع البيانات'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ).centered(),
            ]),
          ),
          if (kDebugMode) // فقط في وضع التطوير
            ListTile(
              leading: const Icon(Icons.bug_report),
              title: const Text('Remote Config Debug'),
              onTap: () => Get.toNamed('/debug-remote-config'),
            ),
        ]).p16().scrollVertical(),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ).py16();
  }

  Widget _buildSettingCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.blue.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 8,
            spreadRadius: 0,
          ),
        ],
      ),
      child: child,
    ).py8();
  }
}
