import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:applovin_max/applovin_max.dart';
import 'package:get/get.dart';

class AppLovinManager extends GetxController {
  // Test credentials - using AppLovin's official test IDs
  static const String _testSdkKey =
      "a1V6P3aswEBxV-iYOX6bjzqNs_xkv7ACLuSzUe5YcppTL4dn2-v8GZNxnI-_dkx2BO6dnipKmyNCzRhHe8d9xz";

  // AppLovin Test ad unit IDs (NOT Google AdMob IDs)
  static const String _testRewardedAdUnitId =
      "b6eba8b976599f90"; // AppLovin test rewarded ad unit

  // Production credentials - update these with your production values
  static const String _productionSdkKey = "YOUR_PRODUCTION_SDK_KEY";
  static const String _productionRewardedAdUnitId =
      "YOUR_PRODUCTION_AD_UNIT_ID";

  // Current configuration
  final bool isTestMode;

  AppLovinManager({this.isTestMode = true});

  String get sdkKey => isTestMode ? _testSdkKey : _productionSdkKey;
  String get rewardedAdUnitId =>
      isTestMode ? _testRewardedAdUnitId : _productionRewardedAdUnitId;

  final isInitialized = false.obs;
  final isRewardedReady = false.obs;
  final isLoading = false.obs;
  Completer<bool>? _rewardedAdCompleter;

  static const int _maxInitRetries = 3;
  int _initRetryCount = 0;
  bool _isInitializing = false;

  // Callback for when a reward is earned
  VoidCallback? _onRewardEarned;

  @override
  void onInit() {
    super.onInit();
    // Initialize with a small delay to ensure the app is fully loaded
    Future.delayed(const Duration(seconds: 1), () {
      initialize().catchError((e) {
        print('AppLovin initialization failed: $e');
      });
    });
  }

  Future<void> initialize() async {
    if (isInitialized.value || _isInitializing) {
      print('AppLovin already initialized or initializing');
      return;
    }

    _isInitializing = true;
    print('Starting AppLovin initialization...');

    try {
      // Check network connectivity first
      final hasConnection = await _checkInternetConnection();
      if (!hasConnection) {
        throw Exception('No internet connection');
      }

      // Set test mode if needed
      if (isTestMode) {
        print('Setting AppLovin test mode');

        // Set test device IDs - use empty list for all devices in test mode
        AppLovinMAX.setTestDeviceAdvertisingIds([]);

        // Enable verbose logging for debugging
        AppLovinMAX.setVerboseLogging(true);
      }

      // Initialize SDK
      print('Initializing AppLovin SDK with key: ${_obfuscateKey(sdkKey)}');
      print('Using ad unit ID: $rewardedAdUnitId');

      // Initialize the SDK
      await AppLovinMAX.initialize(sdkKey);

      // Wait a bit for initialization to complete
      await Future.delayed(const Duration(seconds: 3));

      // Check if SDK is initialized
      final isSdkInitialized = await AppLovinMAX.isInitialized();
      if (isSdkInitialized != true) {
        throw Exception(
            'SDK reported not initialized after initialization attempt');
      }

      isInitialized.value = true;
      _initRetryCount = 0;
      print('✅ AppLovin SDK initialized successfully');

      // Set up listeners
      _setupEventListeners();

      // Start loading an ad in the background after a delay
      Future.delayed(const Duration(seconds: 1), () {
        loadRewardedAd().catchError((e) {
          print('Initial ad load failed: $e');
        });
      });
    } on TimeoutException catch (e) {
      print('❌ AppLovin initialization timeout: $e');
      _initRetryCount++;
      if (_initRetryCount < _maxInitRetries) {
        final delay = _initRetryCount * 3;
        print(
            'Retrying AppLovin initialization in $delay seconds (attempt $_initRetryCount/$_maxInitRetries)');
        await Future.delayed(Duration(seconds: delay));
        _isInitializing = false;
        return initialize();
      }
      rethrow;
    } catch (e) {
      print('❌ AppLovin initialization error: $e');
      _initRetryCount++;
      if (_initRetryCount < _maxInitRetries) {
        final delay = _initRetryCount * 3;
        print(
            'Retrying AppLovin initialization in $delay seconds (attempt $_initRetryCount/$_maxInitRetries)');
        await Future.delayed(Duration(seconds: delay));
        _isInitializing = false;
        return initialize();
      }
      rethrow;
    } finally {
      _isInitializing = false;
    }
  }

  void _setupEventListeners() {
    print('Setting up AppLovin event listeners for ad unit: $rewardedAdUnitId');

    // Set up rewarded ad event listeners
    AppLovinMAX.setRewardedAdListener(RewardedAdListener(
      onAdLoadedCallback: (ad) {
        print('✅ AppLovin rewarded ad loaded successfully: ${ad.adUnitId}');
        isRewardedReady.value = true;
        isLoading.value = false;
        if (_rewardedAdCompleter != null &&
            !_rewardedAdCompleter!.isCompleted) {
          _rewardedAdCompleter!.complete(true);
        }
        _rewardedAdCompleter = null;
      },
      onAdLoadFailedCallback: (adUnitId, error) {
        print('❌ AppLovin ad load failed for unit: $adUnitId');
        print('❌ Error code: ${error.code}, Message: ${error.message}');
        isRewardedReady.value = false;
        isLoading.value = false;

        if (_rewardedAdCompleter != null &&
            !_rewardedAdCompleter!.isCompleted) {
          _rewardedAdCompleter!
              .completeError(Exception('Ad load failed: ${error.message}'));
        }
        _rewardedAdCompleter = null;
      },
      onAdDisplayedCallback: (ad) {
        print('📺 AppLovin ad displayed: ${ad.adUnitId}');
      },
      onAdDisplayFailedCallback: (ad, error) {
        print(
            '❌ AppLovin ad display failed: ${ad.adUnitId} - ${error.code}: ${error.message}');
        isRewardedReady.value = false;

        if (_rewardedAdCompleter != null &&
            !_rewardedAdCompleter!.isCompleted) {
          _rewardedAdCompleter!
              .completeError(Exception('Ad display failed: ${error.message}'));
        }
        _rewardedAdCompleter = null;
      },
      onAdClickedCallback: (ad) {
        print('👆 AppLovin ad clicked: ${ad.adUnitId}');
      },
      onAdHiddenCallback: (ad) {
        print('👋 AppLovin ad hidden: ${ad.adUnitId}');
        isRewardedReady.value = false;

        // Pre-load the next ad after a delay
        Future.delayed(const Duration(seconds: 1), () {
          if (!isLoading.value) {
            loadRewardedAd().catchError((e) {
              print('Next ad preload failed: $e');
            });
          }
        });
      },
      onAdReceivedRewardCallback: (ad, reward) {
        print('🎉 AppLovin reward received: ${reward.label} ${reward.amount}');
        _onRewardEarned?.call();
        if (_rewardedAdCompleter != null &&
            !_rewardedAdCompleter!.isCompleted) {
          _rewardedAdCompleter!.complete(true);
        }
        _rewardedAdCompleter = null;
      },
    ));
  }

  Future<void> loadRewardedAd() async {
    if (isLoading.value) {
      print('⏳ AppLovin ad already loading, skipping...');
      return;
    }

    if (isRewardedReady.value) {
      print('✅ AppLovin ad already loaded and ready');
      return;
    }

    print('🔄 Loading AppLovin rewarded ad...');
    isLoading.value = true;

    try {
      // Don't try to load if SDK isn't initialized
      if (!isInitialized.value) {
        print('🔧 SDK not initialized, initializing first...');
        await initialize();

        // Wait a bit more after initialization
        await Future.delayed(const Duration(seconds: 2));
      }

      // Double-check SDK status
      final isSdkReady = await AppLovinMAX.isInitialized();
      if (isSdkReady != true) {
        throw Exception('SDK not ready for ad loading');
      }

      // Check if ad is already loaded
      final isLoaded = await AppLovinMAX.isRewardedAdReady(rewardedAdUnitId);
      if (isLoaded == true) {
        print('✅ AppLovin ad already loaded in background');
        isRewardedReady.value = true;
        isLoading.value = false;
        return;
      }

      // Set up a completer for the load operation
      _rewardedAdCompleter = Completer<bool>();

      // Load the ad

      print('📡 Requesting AppLovin ad load for unit: $rewardedAdUnitId');
      AppLovinMAX.loadRewardedAd(rewardedAdUnitId);

      // Wait for the load to complete with timeout
      await _rewardedAdCompleter!.future.timeout(
        const Duration(seconds: 20), // Increased timeout
        onTimeout: () {
          print('⏰ AppLovin ad load timed out after 20 seconds');
          isLoading.value = false;
          throw TimeoutException('Ad load timed out after 20 seconds');
        },
      );

      print('✅ AppLovin ad loaded successfully');
    } catch (e) {
      print('❌ AppLovin ad load error: $e');
      isLoading.value = false;
      isRewardedReady.value = false;
      rethrow;
    }
  }

  Future<bool> _checkInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      print('❌ No internet connection');
      return false;
    } catch (e) {
      print('❌ Internet check failed: $e');
      return false;
    }
  }

  String _obfuscateKey(String key) {
    if (key.length <= 8) return key;
    return '${key.substring(0, 4)}...${key.substring(key.length - 4)}';
  }

  Future<bool> showRewardedAd({VoidCallback? onReward}) async {
    try {
      print('🎬 Attempting to show AppLovin rewarded ad...');

      if (!isInitialized.value) {
        print('❌ SDK not initialized');
        return false;
      }

      // Check if ad is ready
      final isAdReady = await AppLovinMAX.isRewardedAdReady(rewardedAdUnitId);
      if (isAdReady != true) {
        print('📥 Ad not ready, attempting to load...');
        await loadRewardedAd();
        // Check again after loading
        final isReadyNow =
            await AppLovinMAX.isRewardedAdReady(rewardedAdUnitId);
        if (isReadyNow != true) {
          print('❌ Failed to load ad for showing');
          return false;
        }
      }

      // Set reward callback
      _onRewardEarned = onReward;

      // Set up completer for show operation
      _rewardedAdCompleter = Completer<bool>();

      // Show the ad
      print('🎥 Showing AppLovin rewarded ad...');
      AppLovinMAX.showRewardedAd(rewardedAdUnitId);

      // Wait for the ad to complete
      final result = await _rewardedAdCompleter!.future.timeout(
        const Duration(seconds: 60), // Longer timeout for ad viewing
        onTimeout: () {
          print('⏰ AppLovin ad show timed out');
          return false;
        },
      );

      print('✅ AppLovin ad show completed with result: $result');
      return result;
    } catch (e) {
      print('❌ Error showing AppLovin ad: $e');
      return false;
    } finally {
      _rewardedAdCompleter = null;
      _onRewardEarned = null;
    }
  }

  // Method to check if ads are available
  Future<bool> isAdAvailable() async {
    if (!isInitialized.value) {
      return false;
    }
    try {
      return await AppLovinMAX.isRewardedAdReady(rewardedAdUnitId) ?? false;
    } catch (e) {
      print('❌ Error checking ad availability: $e');
      return false;
    }
  }

  // Method to force reload an ad
  Future<void> forceReloadAd() async {
    print('🔄 Force reloading AppLovin ad...');
    isRewardedReady.value = false;
    isLoading.value = false;
    await loadRewardedAd();
  }

  @override
  void onClose() {
    if (_rewardedAdCompleter != null && !_rewardedAdCompleter!.isCompleted) {
      _rewardedAdCompleter!.complete(false);
    }
    super.onClose();
  }
}
