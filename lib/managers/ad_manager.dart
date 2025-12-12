import 'dart:async';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'game_manager.dart';
import 'applovin_manager.dart';

class AdManager extends GetxController {
  static AdManager get to => Get.find();

  // IDs de anuncios para diferentes redes
  final Map<String, String> _adUnitIds = {
    'admob_rewarded': kDebugMode
        ? 'ca-app-pub-3940256099942544/5224354917' // ID de prueba
        : 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX', // Reemplaza con tu ID real

    // Puedes añadir IDs para otras redes aquí
    // 'facebook_rewarded': 'tu_id_de_facebook',
    // 'unity_rewarded': 'tu_id_de_unity',
  };

  // Ad state variables
  final RxBool _isRewardedAdLoaded = false.obs;
  final RxBool _isAdLoading = false.obs;
  final RxBool _isNetworkAvailable = true.obs;

  // Current ad network
  final RxString _currentAdNetwork = 'admob'.obs;

  // AdMob ad instance
  RewardedAd? _rewardedAd;

  // AppLovin manager instance
  late AppLovinManager _appLovinManager;

  // Network connectivity subscription
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Acceso al estado de los anuncios
  bool get isRewardedAdLoaded => _isRewardedAdLoaded.value;
  bool get isAdLoading => _isAdLoading.value;
  bool get isNetworkAvailable => _isNetworkAvailable.value;
  String get currentAdNetwork => _currentAdNetwork.value;

  @override
  void onInit() {
    super.onInit();

    // Initialize connectivity
    _setupConnectivityListener();

    // Initialize AppLovinManager first
    _appLovinManager = Get.put(AppLovinManager());
    _initializeAdNetworks();
  }

  Future<void> _initializeAdNetworks() async {
    try {
      // Initialize AdMob
      await MobileAds.instance.initialize();

      // Load first ad
      loadRewardedAd();
    } catch (e) {
      print('Error initializing ad networks: $e');
    }
  }

  void _setupConnectivityListener() async {
    // Verificar el estado actual de la conexión
    var connectivityResult = await Connectivity().checkConnectivity();
    _updateConnectionStatus(connectivityResult);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    _isNetworkAvailable.value =
        !results.contains(ConnectivityResult.none) && results.isNotEmpty;

    if (_isNetworkAvailable.value &&
        !_isRewardedAdLoaded.value &&
        !_isAdLoading.value) {
      // Si la conexión se restablece y no hay anuncio cargado, cargar uno nuevo
      loadRewardedAd();
    }
  }

  @override
  void onClose() {
    // Cancelar la suscripción al monitor de conexión
    _connectivitySubscription?.cancel();
    // Limpiar anuncios al cerrar el administrador
    _rewardedAd?.dispose();
    super.onClose();
  }

  // Cargar anuncio de recompensa
  Future<void> loadRewardedAd() async {
    if (_isAdLoading.value) return;

    // Check network connection before attempting to load
    if (!_isNetworkAvailable.value) {
      Get.snackbar(
        'خطأ في الاتصال',
        'لا يمكن تحميل الإعلان، يرجى التحقق من اتصالك بالإنترنت',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.7),
        colorText: Colors.white,
      );
      return;
    }

    _isAdLoading.value = true;
    _isRewardedAdLoaded.value = false;

    // Try to load AdMob ad first
    await _loadAdMobRewardedAd();

    // If AdMob fails, try AppLovin
    if (!_isRewardedAdLoaded.value) {
      print('AdMob failed, trying AppLovin...');
      await _loadAppLovinRewardedAd();
    }
  }

  Future<void> _loadAdMobRewardedAd() async {
    try {
      await RewardedAd.load(
        adUnitId: _adUnitIds['admob_rewarded']!,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            _rewardedAd = ad;
            _isRewardedAdLoaded.value = true;
            _isAdLoading.value = false;
            _currentAdNetwork.value = 'admob';

            // Configurar listeners de eventos
            _setAdCallbacks(ad);
          },
          onAdFailedToLoad: (LoadAdError error) {
            _isAdLoading.value = false;

            // Determinar tiempo de reintento basado en el tipo de error
            Duration retryDelay;
            if (error.message.contains('network') ||
                error.message.contains('connection')) {
              // Error de red - reintentar después de un período más corto
              retryDelay = const Duration(seconds: 30);
            } else {
              // Otros errores - reintentar después de un período más largo
              retryDelay = const Duration(minutes: 1);
            }

            // Reintentar después de un período
            Future.delayed(retryDelay, loadRewardedAd);
          },
        ),
      );
    } catch (e) {
      _isAdLoading.value = false;
    }
  }

  // Load AppLovin rewarded ad
  Future<void> _loadAppLovinRewardedAd() async {
    try {
      print('🔄 Attempting to load AppLovin ad...');

      if (!_appLovinManager.isInitialized.value) {
        print('AppLovin not initialized, initializing...');
        await _appLovinManager.initialize();
      }

      // Wait a bit for initialization to complete
      await Future.delayed(const Duration(milliseconds: 500));

      if (!_appLovinManager.isInitialized.value) {
        print('❌ AppLovin initialization failed');
        return;
      }

      // Load the ad
      await _appLovinManager.loadRewardedAd();
      // Wait for the ad to be ready with a shorter timeout
      final completer = Completer<bool>();
      late StreamSubscription subscription;

      subscription = _appLovinManager.isRewardedReady.listen((isReady) {
        if (isReady && !completer.isCompleted) {
          print('✅ AppLovin ad loaded successfully');
          completer.complete(true);
        }
      });

      // Set a timeout for ad loading
      Timer(const Duration(seconds: 8), () {
        if (!completer.isCompleted) {
          print('❌ AppLovin ad loading timed out');
          completer.complete(false);
        }
      });

      // Wait for either the ad to load or the timeout
      final adLoaded = await completer.future;

      // Cancel the subscription
      await subscription.cancel();

      if (adLoaded) {
        _isRewardedAdLoaded.value = true;
        _currentAdNetwork.value = 'applovin';
        print('✅ Successfully set AppLovin as active ad network');
      } else {
        print('❌ AppLovin ad failed to load, keeping current network');
      }
    } catch (e) {
      print('❌ Error loading AppLovin ad: $e');
    } finally {
      _isAdLoading.value = false;
    }
  }

  void _setAdCallbacks(RewardedAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (RewardedAd ad) {},
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        ad.dispose();
        _isRewardedAdLoaded.value = false;
        // Cargar nuevo anuncio después de cerrar el actual
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        ad.dispose();
        _isRewardedAdLoaded.value = false;
        // Recargar anuncio en caso de fallo
        loadRewardedAd();
      },
    );
  }

  Future<bool> showRewardedAd({int rewardAmount = 20}) async {
    if (_isAdLoading.value) {
      print('Ad is already loading, please wait...');
      return false;
    }

    _isAdLoading.value = true;

    try {
      // Try to load an ad if none is loaded
      if (!_isRewardedAdLoaded.value) {
        await loadRewardedAd();

        // If still no ad loaded after trying to load one
        if (!_isRewardedAdLoaded.value) {
          Get.snackbar(
            'خطأ',
            'فشل تحميل الإعلان. يرجى المحاولة مرة أخرى',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red.withOpacity(0.7),
            colorText: Colors.white,
          );
          return false;
        }
      }

      // Show the appropriate ad based on the current network
      bool adShown = false;

      try {
        if (_currentAdNetwork.value == 'admob' && _rewardedAd != null) {
          _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (RewardedAd ad) {
              ad.dispose();
              _rewardedAd = null;
              _isRewardedAdLoaded.value = false;
              // Load next ad in background
              loadRewardedAd();
            },
            onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
              print('Failed to show ad: ${error.message}');
              ad.dispose();
              _rewardedAd = null;
              _isRewardedAdLoaded.value = false;
              // Try to load next ad
              loadRewardedAd();
            },
          );

          _rewardedAd!.setImmersiveMode(true);
          _rewardedAd!.show(
            onUserEarnedReward: (AdWithoutView ad, RewardItem rewardItem) {
              _handleRewardEarned(Get.find<GameManager>(),
                  rewardAmount: rewardAmount);
            },
          );
          adShown = true;
        } else if (_currentAdNetwork.value == 'applovin') {
          try {
            adShown = await _appLovinManager.showRewardedAd().timeout(
              const Duration(seconds: 30),
              onTimeout: () {
                print('AppLovin ad show timed out');
                return false;
              },
            );

            if (adShown) {
              _handleRewardEarned(Get.find<GameManager>(),
                  rewardAmount: rewardAmount);
            } else {
              throw Exception('AppLovin ad not shown');
            }
          } catch (e) {
            print('Error showing AppLovin ad: $e');
            // Fall back to AdMob if AppLovin fails
            if (_rewardedAd != null) {
              print('Falling back to AdMob ad...');
              _currentAdNetwork.value = 'admob';
              return await showRewardedAd(rewardAmount: rewardAmount);
            }
            rethrow;
          }
        }

        return adShown;
      } catch (e) {
        print('Error showing ad: $e');
        Get.snackbar(
          'خطأ',
          'حدث خطأ أثناء عرض الإعلان',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.7),
          colorText: Colors.white,
        );

        // Try to load a new ad on error
        loadRewardedAd();
        return false;
      }
    } finally {
      _isAdLoading.value = false;
    }
  }

  void _handleRewardEarned(GameManager gameManager, {int rewardAmount = 20}) {
    // Add gems as reward
    gameManager.addGems(rewardAmount);

    // Decrement remaining ads counter
    gameManager.decrementRemainingAds();

    // Show reward message
    Get.snackbar(
      'تهانينا!',
      'لقد حصلت على $rewardAmount جوهرة',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.withOpacity(0.7),
      colorText: Colors.white,
    );
  }
}
