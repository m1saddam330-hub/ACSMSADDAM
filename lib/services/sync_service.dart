import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';

class SyncService {
  static const _urlKey = 'sync_supabase_url';
  static const _anonKey = 'sync_supabase_key';
  static const _lastSyncKey = 'last_sync_timestamp';

  static Future<void> saveConfig(String url, String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, url.trim());
    await prefs.setString(_anonKey, key.trim());
  }

  static Future<Map<String, String>> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'url': prefs.getString(_urlKey) ?? '',
      'key': prefs.getString(_anonKey) ?? '',
    };
  }

  static Future<String> syncNow() async {
    final config = await loadConfig();
    final baseUrl = config['url']!;
    final apiKey = config['key']!;

    if (baseUrl.isEmpty || apiKey.isEmpty) {
      return 'يرجى إدخال رابط الخادم ومفتاح الربط في الإعدادات أولاً.';
    }

    try {
      final db = await AppDatabase.instance.database;
      final prefs = await SharedPreferences.getInstance();
      final lastSync = prefs.getInt(_lastSyncKey) ?? 0;

      final headers = {
        'apikey': apiKey,
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        'Prefer': 'resolution=merge-duplicates',
      };

      for (final table in ['accounts', 'categories', 'transactions']) {
        // 1. رفع التعديلات المحلية غير المتزامنة (Push)
        final unsynced = await db.query(table, where: 'is_synced = 0');
        if (unsynced.isNotEmpty) {
          final payload = unsynced.map((row) {
            final copy = Map<String, dynamic>.from(row);
            copy.remove('is_synced');
            return copy;
          }).toList();

          final pushRes = await http.post(
            Uri.parse('$baseUrl/rest/v1/$table'),
            headers: headers,
            body: jsonEncode(payload),
          );

          if (pushRes.statusCode >= 200 && pushRes.statusCode < 300) {
            for (final row in unsynced) {
              await db.update(table, {'is_synced': 1}, where: 'id = ?', whereArgs: [row['id']]);
            }
          }
        }

        // 2. جلب التحديثات من الخادم السحابي (Pull)
        final pullRes = await http.get(
          Uri.parse('$baseUrl/rest/v1/$table?updated_at=gt.$lastSync'),
          headers: headers,
        );

        if (pullRes.statusCode == 200) {
          final List remoteRows = jsonDecode(pullRes.body);
          for (final item in remoteRows) {
            final map = Map<String, dynamic>.from(item);
            map['is_synced'] = 1;
            await db.insert(table, map, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        }
      }

      await prefs.setInt(_lastSyncKey, DateTime.now().millisecondsSinceEpoch);
      return 'تمت المزامنة بنجاح بين الهاتف والكمبيوتر.';
    } catch (e) {
      return 'تعذر الاتصال بالخادم: $e';
    }
  }
}
