import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/game_controller.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/managers/ad_manager.dart';
import '../game/components/player_component.dart';
import '../game/space_shooter_game.dart';
import '../game/overlays/pause_menu_overlay.dart';
import '../game/overlays/level_up_overlay.dart';
import '../managers/game_manager.dart';
import 'package:space_shooter_game/game/overlays/overlay_keys.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameController? _gameController;
  bool _isRestarting = false;
  bool _isInitialized = false;

  GameController get gameController {
    _gameController ??= Get.find<GameController>();
    return _gameController!;
  }

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  @override
  void dispose() {
    _gameController?.dispose();
    super.dispose();
  }

  Future<void> _initializeGame() async {
    if (_isRestarting) return;

    try {
      setState(() {
        _isRestarting = true;
        _isInitialized = false;
      });

      // Limpiar el controlador existente si existe
      if (_gameController != null) {
        await _gameController!.resetGame();
        _gameController = null;
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Crear nuevo controlador de juego
      final newController = GameController(
        selectedLevel: Get.arguments?['selectedLevel'],
      );

      // Inicializar el juego
      await newController.initializeGame();

      // Actualizar estado
      if (mounted) {
        setState(() {
          _gameController = newController;
          _isInitialized = true;
          _isRestarting = false;
        });
      }
    } catch (e) {
      debugPrint('Error initializing game: $e');
      if (mounted) {
        setState(() {
          _isRestarting = false;
        });
        // Mostrar error al usuario
        Get.snackbar(
          'خطأ',
          'فشل في تحميل اللعبة',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> _handleRestart() async {
    if (_isRestarting) return;

    try {
      setState(() {
        _isRestarting = true;
      });

      if (kDebugMode) {
        print('🔄 Handling restart in GameScreen');
      }

      // Get current level before restart
      final currentLevel = gameController.selectedLevel ??
          Get.find<PlayerController>().player.value.level;

      if (kDebugMode) {
        print('🎯 Restarting at level: $currentLevel');
      }

      // Reset the current game
      if (gameController.game.value != null) {
        await gameController.game.value!.restart();
      } else {
        // If game is null, reinitialize completely
        await _initializeGame();
      }
    } catch (e) {
      debugPrint('Error in _handleRestart: $e');
      if (mounted) {
        Get.snackbar(
          'خطأ',
          'فشل في إعادة تشغيل اللعبة',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRestarting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading if controller is not initialized yet
    if (_gameController == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'جاري تحميل اللعبة...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Obx(() {
      if (gameController.hasError.value) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Get.back(),
            ),
          ),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'حدث خطأ أثناء تحميل اللعبة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                if (gameController.errorMessage.value.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      gameController.errorMessage.value,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => gameController.initializeGame(),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        );
      }

      if (!gameController.isInitialized.value ||
          gameController.game.value == null) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
                const SizedBox(height: 20),
                const Text(
                  'جاري تحميل اللعبة...',
                  style: TextStyle(
                    fontSize: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return WillPopScope(
        onWillPop: () async {
          gameController.onClose();
          return true;
        },
        child: Scaffold(
          body: Obx(() {
            if (!_isInitialized ||
                _isRestarting ||
                _gameController?.game.value == null) {
              return const Center(child: CircularProgressIndicator());
            }

            return GestureDetector(
              onTapDown: (details) {
                // تحويل الموقع إلى إحداثيات اللعبة
                final game = gameController.game.value!;
                final renderBox = context.findRenderObject() as RenderBox?;
                if (renderBox != null) {
                  final localPosition =
                      renderBox.globalToLocal(details.globalPosition);

                  // البحث عن اللاعب وتحريكه
                  final playerComponents =
                      game.children.whereType<PlayerComponent>();
                  if (playerComponents.isNotEmpty) {
                    final player = playerComponents.first;

                    final newX = localPosition.dx.clamp(
                        50.0, // مسافة أكبر من الحافة اليسرى
                        game.size.x - 50.0 // مسافة أكبر من الحافة اليمنى
                        );
                    final newY = localPosition.dy.clamp(
                        100.0, // منع الوصول للجزء العلوي تماماً
                        game.size.y - 100.0 // منع الوصول للجزء السفلي تماماً
                        );

                    player.position = Vector2(newX, newY);
                    print(
                        'Player moved via GestureDetector to: ${player.position}');
                  }
                }
              },
              onPanUpdate: (details) {
                // نفس المنطق للسحب
                final game = gameController.game.value!;
                final renderBox = context.findRenderObject() as RenderBox?;
                if (renderBox != null) {
                  final localPosition =
                      renderBox.globalToLocal(details.globalPosition);

                  final playerComponents =
                      game.children.whereType<PlayerComponent>();
                  if (playerComponents.isNotEmpty) {
                    final player = playerComponents.first;

                    final newX = localPosition.dx.clamp(
                        player.size.x / 2, game.size.x - player.size.x / 2);
                    final newY = localPosition.dy.clamp(
                        player.size.y / 2, game.size.y - player.size.y / 2);

                    player.position = Vector2(newX, newY);
                  }
                }
              },
              child: GameWidget<SpaceShooterGame>(
                game: gameController.game.value!,
                overlayBuilderMap: {
                  OverlayKeys.gameOver: (context, game) {
                    return GameOverOverlay(
                      game: game,
                      onRestart: _handleRestart,
                    );
                  },
                  OverlayKeys.pauseMenu: (context, game) {
                    return PauseMenuOverlay(
                      game: game,
                    );
                  },
                  OverlayKeys.levelUp: (context, game) {
                    return LevelUpOverlay(
                      game: game,
                    );
                  },
                  OverlayKeys.mainMenu: (context, game) {
                    return MainMenuButton(
                      game: game,
                    );
                  },
                },
              ),
            );
          }),
        ),
      );
    });
  }
}

// شاشة انتهاء اللعبة
class GameOverOverlay extends StatefulWidget {
  final SpaceShooterGame game;
  final VoidCallback? onRestart;
  final VoidCallback? onContinue;

  const GameOverOverlay({
    super.key,
    required this.game,
    this.onRestart,
    this.onContinue,
  });

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay> {
  late final GameManager _gameManager;
  late final AdManager _adManager;
  bool _canUseContinue = true;
  bool _isLoadingAd = false;

  @override
  void initState() {
    super.initState();
    _gameManager = Get.find<GameManager>();
    _adManager = Get.find<AdManager>();

    // فحص إذا كان قد تم استخدام المتابعة من قبل في هذه الجلسة
    _canUseContinue = !widget.game.hasUsedContinue;
  }

  Future<void> _saveGameData() async {
    try {
      await _gameManager.saveGame();
    } catch (e) {
      debugPrint('Error saving game data: $e');
    }
  }

  Future<void> _handleReturnToMainMenu() async {
    try {
      await _saveGameData();
      if (mounted) {
        Get.offAllNamed('/home');
      }
    } catch (e) {
      debugPrint('Error during return to main menu: $e');
      if (mounted) {
        Get.offAllNamed('/home');
      }
    }
  }

  Future<void> _handleRestart() async {
    try {
      await _saveGameData();
      if (widget.onRestart != null) {
        widget.onRestart!();
      } else if (mounted) {
        // إعادة تشغيل اللعبة
        widget.game.overlays.remove('gameOver');
        await widget.game.restart();
      }
    } catch (e) {
      debugPrint('Error restarting game: $e');
      if (mounted) {
        Get.snackbar(
          'خطأ',
          'حدث خطأ أثناء إعادة تشغيل اللعبة',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  Future<void> _handleContinueWithAd() async {
    if (!_canUseContinue || _isLoadingAd) return;

    try {
      setState(() => _isLoadingAd = true);

      Get.snackbar(
        'جاري التحميل',
        'جاري تحميل إعلان المكافأة...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.blue.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.hourglass_empty, color: Colors.white),
      );

      final success = await _adManager.showRewardedAd(rewardAmount: 0);

      if (success) {
        widget.game.hasUsedContinue = true;
        _continueGame();

        Get.snackbar(
          '🎉 تهانينا!',
          'تم استئناف اللعبة بنجاح!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          icon: const Icon(Icons.play_arrow, color: Colors.white),
        );
      } else {
        Get.snackbar(
          'خطأ',
          'فشل في عرض الإعلان. يرجى المحاولة مرة أخرى',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          icon: const Icon(Icons.error, color: Colors.white),
        );
      }
    } catch (e) {
      print('خطأ في عرض الإعلان للمتابعة: $e');
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء عرض الإعلان',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.error, color: Colors.white),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingAd = false);
      }
    }
  }

  void _continueGame() {
    // إعادة تشغيل اللعبة مع الحفاظ على النقاط والحالة
    widget.game.continueAfterGameOver();

    // إخفاء overlay
    widget.game.overlays.remove('gameOver');

    // استئناف اللعبة
    widget.game.resumeEngine();
  }

  @override
  Widget build(BuildContext context) {
    final gameData = widget.game.getGameData();

    return WillPopScope(
      onWillPop: () async {
        await _handleReturnToMainMenu();
        return false;
      },
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.red[900]!.withOpacity(0.9),
                Colors.black.withOpacity(0.9),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.red, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // أيقونة انتهاء اللعبة
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Icon(
                  Icons.dangerous,
                  size: 50,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 16),

              // عنوان انتهاء اللعبة
              const Text(
                'انتهت اللعبة',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      offset: Offset(2, 2),
                      blurRadius: 4,
                      color: Colors.black,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // إحصائيات اللعبة
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  children: [
                    _buildGameStat(
                        'المستوى', '${gameData['level']}', Icons.timeline),
                    _buildGameStat(
                        'النقاط', '${gameData['score']}', Icons.star),
                    _buildGameStat(
                        'المجوهرات', '${gameData['gems']}', Icons.diamond),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // زر المتابعة بعد مشاهدة الإعلان (إذا كان متاحاً)
              if (_canUseContinue) ...[
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green[700]!, Colors.green[500]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isLoadingAd ? null : _handleContinueWithAd,
                    icon: _isLoadingAd
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.play_circle_fill, size: 28),
                    label: Text(
                      _isLoadingAd
                          ? 'جاري التحميل...'
                          : 'شاهد إعلان وتابع اللعب',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // نص توضيحي
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.amber.withOpacity(0.3)),
                  ),
                  child: const Text(
                    '⚡ يمكنك المتابعة مرة واحدة فقط',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // الأزرار الأخرى
              Row(
                children: [
                  // زر إعادة المحاولة
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.orange[700]!, Colors.orange[500]!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _handleRestart,
                        icon: const Icon(Icons.refresh, size: 24),
                        label: const Text(
                          'إعادة المحاولة',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // زر العودة للقائمة الرئيسية
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.grey[700]!, Colors.grey[600]!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _handleReturnToMainMenu,
                        icon: const Icon(Icons.home, size: 24),
                        label: const Text(
                          'القائمة الرئيسية',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameStat(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.white70,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white24),
            ),
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// زر العودة للقائمة الرئيسية
class MainMenuButton extends StatelessWidget {
  final SpaceShooterGame game;

  const MainMenuButton({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    // إيقاف محرك اللعبة
    game.pauseEngine();

    // إزالة جميع المكونات
    game.removeAll(game.children);

    // إزالة الـ overlays
    game.overlays.clear();

    // العودة للقائمة الرئيسية
    Get.offAllNamed('/home');

    return const SizedBox.shrink();
  }
}
