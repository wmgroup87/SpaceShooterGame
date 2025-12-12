import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SyncService {
  static const String _syncUrl = 'https://your-api.com/sync';

  // مزامنة البيانات
  static Future<void> syncData() async {
    try {
      // جلب البيانات المحلية
      final localData = await _getLocalData();

      // رفع البيانات للخادم
      final response = await http.post(
        Uri.parse(_syncUrl),
        body: jsonEncode(localData),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final serverData = jsonDecode(response.body);
        await _mergeData(localData, serverData);
      }
    } catch (e) {
      print('خطأ في المزامنة: $e');
      // الاستمرار بالبيانات المحلية
    }
  }

  static Future<Map<String, dynamic>> _getLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'score': prefs.getInt('high_score') ?? 0,
      'level': prefs.getInt('current_level') ?? 1,
      'gems': prefs.getInt('gems') ?? 0,
    };
  }

  static Future<void> _mergeData(
      Map<String, dynamic> local, Map<String, dynamic> server) async {
    final prefs = await SharedPreferences.getInstance();

    // دمج البيانات (أخذ الأعلى)
    final highScore = math.max<int>(local['score'] ?? 0, server['score'] ?? 0);
    final maxLevel = math.max<int>(local['level'] ?? 1, server['level'] ?? 1);
    final totalGems = (local['gems'] ?? 0) + (server['gems'] ?? 0);

    await prefs.setInt('high_score', highScore);
    await prefs.setInt('current_level', maxLevel);
    await prefs.setInt('gems', totalGems);
  }
}
