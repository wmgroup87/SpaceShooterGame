import 'package:flame_audio/flame_audio.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioManager extends GetxController {
  static AudioManager get to => Get.find();

  // حالة الصوت
  final RxBool _soundEnabled = true.obs;
  final RxBool _musicEnabled = true.obs;
  final RxDouble _soundVolume = 1.0.obs;
  final RxDouble _musicVolume = 0.8.obs;

  // حالة تحميل الأصوات
  final RxBool _soundsLoaded = false.obs;
  final RxBool _hasError = false.obs;

  // الحصول على حالة الصوت
  bool get soundEnabled => _soundEnabled.value;
  bool get musicEnabled => _musicEnabled.value;
  double get soundVolume => _soundVolume.value;
  double get musicVolume => _musicVolume.value;
  bool get soundsLoaded => _soundsLoaded.value;
  bool get hasError => _hasError.value;

  // Rx getters
  RxBool get soundEnabledRx => _soundEnabled;
  RxBool get musicEnabledRx => _musicEnabled;
  RxDouble get soundVolumeRx => _soundVolume;
  RxDouble get musicVolumeRx => _musicVolume;

  // مسارات الأصوات
  static const String _explosionPath = 'explosion.mp3';
  static const String _gameOverPath = 'game_over.mp3';
  static const String _gameMusicPath = 'game-music.mp3';
  static const String _laserPath = 'laser.mp3';
  static const String _levelUpPath = 'levelUp.mp3';
  static const String _powerupPath = 'powerup.mp3';

  // حالة تشغيل الموسيقى
  bool _isMusicPlaying = false;

  // Throttle timers for sound effects
  DateTime? _lastExplosionTime;
  DateTime? _lastLaserTime;
  static const _minSoundInterval = Duration(milliseconds: 50);

  @override
  void onInit() {
    super.onInit();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _loadSettings();
      await _preloadSounds();
      _soundsLoaded.value = true;
      _hasError.value = false;
    } catch (e) {
      _handleError('Error initializing audio', e);
    }
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled.value = prefs.getBool('sound_enabled') ?? true;
      _musicEnabled.value = prefs.getBool('music_enabled') ?? true;
      _soundVolume.value = prefs.getDouble('sound_volume') ?? 1.0;
      _musicVolume.value = prefs.getDouble('music_volume') ?? 0.8;
    } catch (e) {
      _handleError('Error loading audio settings', e);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sound_enabled', _soundEnabled.value);
      await prefs.setBool('music_enabled', _musicEnabled.value);
      await prefs.setDouble('sound_volume', _soundVolume.value);
      await prefs.setDouble('music_volume', _musicVolume.value);
    } catch (e) {
      _handleError('Error saving audio settings', e);
    }
  }

  void _handleError(String message, dynamic error) {
    _hasError.value = true;
  }

  // تحميل الأصوات مسبقاً
  Future<void> _preloadSounds() async {
    try {
      // Reset the audio cache first
      await FlameAudio.audioCache.clearAll();

      // Configure audio cache
      FlameAudio.audioCache.prefix = 'assets/audio/';

      // Load sounds one by one to better handle errors
      final sounds = [
        _explosionPath,
        _gameOverPath,
        _gameMusicPath,
        _laserPath,
        _levelUpPath,
        _powerupPath,
      ];

      for (final sound in sounds) {
        try {
          await FlameAudio.audioCache.load(sound);
        } catch (e) {
          _handleError('Error loading sound: $sound', e);
        }
      }
    } catch (e) {
      _handleError('Error in preloading sounds', e);
      rethrow;
    }
  }

  // تشغيل الأصوات
  Future<void> _playSoundSafely(String path) async {
    if (!_soundEnabled.value || !_soundsLoaded.value) return;

    try {
      await FlameAudio.play(path, volume: _soundVolume.value);
    } catch (e) {
      _handleError('Error playing sound: $path', e);
    }
  }

  void playExplosion() {
    if (!_canPlaySound(_lastExplosionTime)) return;
    _lastExplosionTime = DateTime.now();
    _playSoundSafely(_explosionPath);
  }

  void playGameOver() {
    _playSoundSafely(_gameOverPath);
  }

  void playLaser() {
    if (!_canPlaySound(_lastLaserTime)) return;
    _lastLaserTime = DateTime.now();
    _playSoundSafely(_laserPath);
  }

  void playLevelUp() {
    _playSoundSafely(_levelUpPath);
  }

  void playPowerup() {
    _playSoundSafely(_powerupPath);
  }

  // تشغيل موسيقى اللعبة
  Future<void> playGameMusic() async {
    if (!_musicEnabled.value || _isMusicPlaying || !_soundsLoaded.value) return;

    try {
      await FlameAudio.bgm.stop(); // Stop any existing music first
      await FlameAudio.bgm.play(_gameMusicPath, volume: _musicVolume.value);
      _isMusicPlaying = true;
    } catch (e) {
      _handleError('Error playing game music', e);
      _isMusicPlaying = false;
    }
  }

  // إيقاف موسيقى اللعبة
  Future<void> stopGameMusic() async {
    if (!_isMusicPlaying) return;

    try {
      await FlameAudio.bgm.stop();
      _isMusicPlaying = false;
    } catch (e) {
      _handleError('Error stopping game music', e);
    }
  }

  // إيقاف جميع الأصوات
  Future<void> stopAllSounds() async {
    try {
      await FlameAudio.audioCache.clearAll();
      await stopGameMusic();
    } catch (e) {
      _handleError('Error stopping all sounds', e);
    }
  }

  // اختبار الصوت
  void playTestSound() {
    _playSoundSafely(_laserPath);
  }

  bool _canPlaySound(DateTime? lastPlayTime) {
    if (lastPlayTime == null) return true;
    return DateTime.now().difference(lastPlayTime) > _minSoundInterval;
  }

  // تعيين حالة الصوت
  void setSoundEnabled(bool enabled) {
    _soundEnabled.value = enabled;
    if (!enabled) {
      stopAllSounds();
    }
    _saveSettings();
  }

  void setMusicEnabled(bool enabled) {
    _musicEnabled.value = enabled;
    if (enabled && !_isMusicPlaying) {
      playGameMusic();
    } else if (!enabled) {
      stopGameMusic();
    }
    _saveSettings();
  }

  void setSoundVolume(double volume) {
    _soundVolume.value = volume;
    _saveSettings();
  }

  void setMusicVolume(double volume) {
    _musicVolume.value = volume;
    if (_isMusicPlaying) {
      FlameAudio.bgm.audioPlayer.setVolume(volume);
    }
    _saveSettings();
  }

  @override
  void onClose() {
    stopAllSounds();
    super.onClose();
  }

  // إعادة تحميل الأصوات في حالة حدوث خطأ
  Future<void> reloadSounds() async {
    _hasError.value = false;
    _soundsLoaded.value = false;
    await _initialize();
  }
}
