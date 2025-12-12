import 'dart:convert';

import 'package:http/http.dart' as http;

class LeaderboardService {
  static const String _baseUrl = 'https://your-simple-api.com';

  // رفع النتيجة
  static Future<bool> submitScore(int score, String playerName) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/scores'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'player': playerName,
          'score': score,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('خطأ في رفع النتيجة: $e');
      return false;
    }
  }

  // جلب أفضل النتائج
  static Future<List<Map<String, dynamic>>> getTopScores() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/leaderboard'));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      }

      return [];
    } catch (e) {
      print('خطأ في جلب النتائج: $e');
      return [];
    }
  }
}
