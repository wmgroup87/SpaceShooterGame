import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SaveManager {
  static const String _saveKey = 'game_save_data';

  static Future<void> saveGameState(Map<String, dynamic> gameData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(gameData);
      await prefs.setString(_saveKey, jsonString);

      // حفظ نسخة احتياطية
      await prefs.setString('${_saveKey}_backup', jsonString);
    } catch (e) {
      print('خطأ في حفظ البيانات: $e');
      throw Exception('فشل في حفظ تقدم اللعبة');
    }
  }

  static Future<Map<String, dynamic>?> loadGameState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_saveKey);

      if (jsonString != null) {
        return jsonDecode(jsonString) as Map<String, dynamic>;
      }

      // محاولة تحميل النسخة الاحتياطية
      final backupString = prefs.getString('${_saveKey}_backup');
      if (backupString != null) {
        return jsonDecode(backupString) as Map<String, dynamic>;
      }

      return null;
    } catch (e) {
      print('خطأ في تحميل البيانات: $e');
      return null;
    }
  }
}
