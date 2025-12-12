class PerformanceMonitor {
  static int _frameCount = 0;
  static DateTime _lastFpsCheck = DateTime.now();
  static double _currentFps = 0;

  static void updateFrame() {
    _frameCount++;
    final now = DateTime.now();
    final elapsed = now.difference(_lastFpsCheck).inMilliseconds;

    if (elapsed >= 1000) {
      _currentFps = _frameCount * 1000 / elapsed;
      _frameCount = 0;
      _lastFpsCheck = now;

      // تحذير إذا انخفض الأداء
      if (_currentFps < 30) {
        print('تحذير: انخفاض الأداء - FPS: $_currentFps');
      }
    }
  }

  static double get currentFps => _currentFps;
}
