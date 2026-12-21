import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan draft form Lapor Kendala per user ID di SharedPreferences.
class IssueDraftStorage {
  static String keyForUser(int userId) => 'kendalaku_issue_draft_user_$userId';

  static Future<Map<String, dynamic>?> load(int userId) async {
    if (userId <= 0) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(keyForUser(userId));
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final hasContent = (decoded['order_id'] != null) ||
            (decoded['category_id'] != null) ||
            ((decoded['judul'] as String? ?? '').trim().isNotEmpty) ||
            ((decoded['deskripsi'] as String? ?? '').trim().isNotEmpty) ||
            (decoded['assigned_to'] != null) ||
            ((decoded['prioritas'] as String? ?? 'sedang') != 'sedang');
        return hasContent ? decoded : null;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> save(int userId, Map<String, dynamic> draft) async {
    if (userId <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyForUser(userId), jsonEncode(draft));
  }

  static Future<void> clear(int userId) async {
    if (userId <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyForUser(userId));
  }
}
