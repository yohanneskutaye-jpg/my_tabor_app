// New file. Self-registration + approvals API (plain PHP endpoints, same style as ApiService).
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class RegResult {
  final bool ok;
  final String message;
  final String? telegramLink;
  RegResult(this.ok, this.message, [this.telegramLink]);
}

class RegistrationService {
  static const _plain = {'Content-Type': 'application/json', 'Accept': 'application/json'};
  static const _t = Duration(seconds: 20);
  static String get _base => ApiService.baseUrl;

  static Future<Map<String, String>> _auth() async => {
        ..._plain,
        'Authorization': 'Bearer ${await ApiService.getToken()}',
      };

  // ── Public (no login) ─────────────────────────────────────────────────────
  static Future<RegResult> register(Map<String, dynamic> data) async {
    try {
      final res = await http.post(Uri.parse('$_base/register.php'), headers: _plain, body: jsonEncode(data)).timeout(_t);
      final b = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (b['success'] == true) {
        return RegResult(true, b['message']?.toString() ?? 'Registered', b['telegram_link']?.toString());
      }
      return RegResult(false, b['error']?.toString() ?? b['message']?.toString() ?? 'Registration failed');
    } catch (_) {
      return RegResult(false, 'No connection. Please try again.');
    }
  }

  /// pending | approved | rejected | not_found | error
  static Future<String> status(String mobile) async {
    try {
      final res = await http
          .get(Uri.parse('$_base/register_status.php?mobile=${Uri.encodeComponent(mobile)}'), headers: _plain)
          .timeout(_t);
      return (jsonDecode(res.body)['status'] ?? 'error').toString();
    } catch (_) {
      return 'error';
    }
  }

  /// [{category, ministries: [{id, name}]}]
  static Future<List<Map<String, dynamic>>> ministries() async {
    try {
      final res = await http.get(Uri.parse('$_base/ministries.php'), headers: _plain).timeout(_t);
      return (jsonDecode(utf8.decode(res.bodyBytes)) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  // ── Admin / Elder (JWT + their mobile, same as assign_role.php) ───────────
  static Future<List<Map<String, dynamic>>> pending(String approverMobile) async {
    final res = await http
        .get(Uri.parse('$_base/approvals.php?mobile=${Uri.encodeComponent(approverMobile)}'), headers: await _auth())
        .timeout(_t);
    if (res.statusCode != 200) throw Exception('Could not load (${res.statusCode})');
    return (jsonDecode(utf8.decode(res.bodyBytes)) as List).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> decide({
    required String approverMobile,
    required int keyu,
    required String decision, // approved | rejected
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$_base/approvals.php'),
              headers: await _auth(),
              body: jsonEncode({'approver_mobile': approverMobile, 'keyu': keyu, 'decision': decision}))
          .timeout(_t);
      final b = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return {'success': b['success'] == true, 'message': b['message'] ?? b['error'] ?? 'Failed', 'status': b['status']};
    } catch (_) {
      return {'success': false, 'message': 'Connection error'};
    }
  }
}

/// Remembers a registration that is still waiting, so the waiting screen returns on every app start.
class PendingStore {
  static const _k = 'pending_reg_mobile';
  static Future<void> save(String mobile) async => (await SharedPreferences.getInstance()).setString(_k, mobile);
  static Future<String?> mobile() async => (await SharedPreferences.getInstance()).getString(_k);
  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_k);
}
