// ============================================================
// api_service.dart — Full API Service with JWT Token Auth
// ============================================================
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiService {
  static const String baseUrl = 'https://tabormekaneyesus.church/john/tabor_api';
  static const Duration _timeout = Duration(seconds: 15);

  // ── Token helpers ─────────────────────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  static Future<String> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token') ?? '';
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // ── Session activity tracking (used to make the 30-min ────────────────────
  // inactivity timeout survive Android killing the app process) ─────────────
  static Future<void> saveLastActive() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_active', DateTime.now().toIso8601String());
  }

  static Future<String?> getLastActive() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('last_active');
  }

  /// Returns headers with JWT token for authenticated requests
  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Plain headers for login only (no token needed)
  static const Map<String, String> _plainHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ── Connection ────────────────────────────────────────────────────────────
  static Future<bool> checkConnection() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/test.php'), headers: _plainHeaders)
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> loginWithError(
      String mobile, String password) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/login.php'),
              headers: _plainHeaders,
              body: jsonEncode({'mobile': mobile, 'password': password}))
          .timeout(_timeout);

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true) {
          final member = Member.fromJson(data['member']);

          // Save JWT token
          if (data['token'] != null) {
            await saveToken(data['token'].toString());
          }

          // Save member data locally
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('member_data', jsonEncode(data['member']));
          await prefs.setString('member_mobile', mobile);

          return {'success': true, 'member': member};
        }
        return {
          'success': false,
          'error': data['error'] ?? 'Invalid credentials'
        };
      }
      return {'success': false, 'error': 'Server error (${res.statusCode})'};
    } catch (_) {
      return {
        'success': false,
        'error': 'Cannot connect to server. Check your internet.'
      };
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('member_data');
    await prefs.remove('member_mobile');
    await prefs.remove('member_password');
    await prefs.remove('last_active');
    await clearToken();
  }

  static Future<Member?> getCachedMember() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('member_data');
    if (data != null) {
      try {
        return Member.fromJson(jsonDecode(data));
      } catch (_) {}
    }
    return null;
  }

  static Future<String?> getCachedMobile() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('member_mobile');
  }

  // ── Members ───────────────────────────────────────────────────────────────
  static Future<List<Member>> getMembers() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/members.php'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final List list = data is List ? data : (data['members'] ?? []);
        return list.map((e) => Member.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<List<Member>> getAllMembers() async => getMembers();

  // ── Events ────────────────────────────────────────────────────────────────
  static Future<List<ChurchEvent>> getEvents() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/events.php'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => ChurchEvent.fromJson(e)).toList();
      }
    } catch (_) {}
    return _mockEvents();
  }

  static Future<Map<String, dynamic>> postEvent(
      {required String mobile,
      required String title,
      required String date,
      required String content}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/manage_events.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'mobile': mobile,
                'Title': title,
                'Date': date,
                'content': content
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteEvent(
      {required String mobile, required int eventId}) async {
    try {
      final req =
          http.Request('DELETE', Uri.parse('$baseUrl/manage_events.php'));
      req.headers.addAll(await _authHeaders());
      req.body = jsonEncode({'mobile': mobile, 'event_id': eventId});
      final streamed = await req.send().timeout(_timeout);
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Announcements ──────────────────────────────────────────────────────────
  static Future<List<Announcement>> getAnnouncements() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/announcements.php'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => Announcement.fromJson(e)).toList();
      }
    } catch (_) {}
    return _mockAnnouncements();
  }

  static Future<Map<String, dynamic>> postAnnouncement(
      {required String mobile,
      required String title,
      required String content}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/manage_announcements.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'mobile': mobile, 'title': title, 'content': content}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteAnnouncement(
      {required String mobile, required int announcementId}) async {
    try {
      final req = http.Request(
          'DELETE', Uri.parse('$baseUrl/manage_announcements.php'));
      req.headers.addAll(await _authHeaders());
      req.body =
          jsonEncode({'mobile': mobile, 'announcement_id': announcementId});
      final streamed = await req.send().timeout(_timeout);
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Bank Accounts ──────────────────────────────────────────────────────────
  static Future<List<BankAccount>> getBankAccounts() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/accounts.php'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => BankAccount.fromJson(e)).toList();
      }
    } catch (_) {}
    return _mockAccounts();
  }

  static Future<Map<String, dynamic>> addBankAccount(
      {required String mobile,
      required String bankName,
      required String accountNumber,
      required String branch}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/finance.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'mobile': mobile,
                'action': 'add_bank',
                'Bank_Name': bankName,
                'Account_Number': accountNumber,
                'Branch': branch
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteBankAccount(
      {required String mobile, required int bankId}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/finance.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'mobile': mobile, 'action': 'delete_bank', 'bank_id': bankId}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Giving ─────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> submitOffering(
      {required String mobile,
      required String amount,
      required String trcode}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/offering.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'na': mobile, 'Amount': amount, 'Trcode': trcode}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> submitTithe(
      {required String mobile,
      required String amount,
      required String trcode}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/tithe.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'na': mobile, 'Amount': amount, 'Trcode': trcode}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> submitGiving(
      {required String mobile,
      required String amount,
      required String trcode,
      required String purpose}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/giving.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'na': mobile,
                'Amount': amount,
                'Trcode': trcode,
                'ya': purpose
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Giving History ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getGivingHistory(String mobile) async {
    try {
      final res = await http
          .get(
              Uri.parse(
                  '$baseUrl/history.php?mobile=${Uri.encodeComponent(mobile)}'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return {
          'success': data['success'] == true,
          'history': (data['history'] as List? ?? [])
              .map((e) => GivingRecord.fromJson(e))
              .toList(),
          'totals': data['totals'] ?? {},
        };
      }
    } catch (_) {}
    return {'success': false, 'history': <GivingRecord>[], 'totals': {}};
  }

  // ── Finance ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getAllGivingRecords(
      String mobile) async {
    try {
      final res = await http
          .get(
              Uri.parse(
                  '$baseUrl/finance.php?mobile=${Uri.encodeComponent(mobile)}&type=all_giving'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return {
          'success': data['success'] == true,
          'records': (data['records'] as List? ?? [])
              .map((e) => GivingRecord.fromJson(e))
              .toList(),
          'count': data['count'] ?? 0,
        };
      }
    } catch (_) {}
    return {'success': false, 'records': <GivingRecord>[], 'count': 0};
  }

  static Future<FinanceSummary?> getFinanceSummary(String mobile) async {
    try {
      final res = await http
          .get(
              Uri.parse(
                  '$baseUrl/finance.php?mobile=${Uri.encodeComponent(mobile)}&type=summary'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        return FinanceSummary.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)));
      }
    } catch (_) {}
    return null;
  }

  // ── Role Assignment ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> assignRole(
      {required String adminMobile,
      required String targetMobile,
      required String role}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/assign_role.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'admin_mobile': adminMobile,
                'target_mobile': targetMobile,
                'role': role
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Member Management ─────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> addMember(
      Map<String, dynamic> data) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/manage_member.php'),
              headers: await _authHeaders(),
              body: jsonEncode({'action': 'add', ...data}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> editMember(
      Map<String, dynamic> data) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/manage_member.php'),
              headers: await _authHeaders(),
              body: jsonEncode({'action': 'edit', ...data}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteMember(
      {required String adminMobile, required String targetMobile}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/manage_member.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'delete',
                'admin_mobile': adminMobile,
                'target_mobile': targetMobile,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Change own password (member self-service) ─────────────────────────────
  static Future<Map<String, dynamic>> changeOwnPassword({
    required String mobile,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/manage_member.php'),
            headers: await _authHeaders(),
            body: jsonEncode({
              'action': 'change_password',
              'mobile': mobile,
              'current_password': currentPassword,
              'new_password': newPassword,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Admin resets any member's password ───────────────────────────────────
  static Future<Map<String, dynamic>> resetMemberPassword({
    required String adminMobile,
    required String targetMobile,
    required String newPassword,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/manage_member.php'),
            headers: await _authHeaders(),
            body: jsonEncode({
              'action': 'reset_password',
              'admin_mobile': adminMobile,
              'target_mobile': targetMobile,
              'new_password': newPassword,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Letter Requests ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> submitLetterRequest(
      LetterRequest request) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/letter_request.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'memberName': request.memberName,
                'memberMobile': request.memberMobile,
                'letterType': request.letterType,
                'purpose': request.purpose,
                'requestDate': request.requestDate,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<List<LetterRequest>> getMyLetterRequests(
      String mobile) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/letter_request.php?mobile=$mobile'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is List) {
          return data.map((e) => LetterRequest.fromJson(e)).toList();
        }
        if (data['requests'] != null) {
          return (data['requests'] as List)
              .map((e) => LetterRequest.fromJson(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> getAllLetterRequests(
      {required String mobile, String status = ''}) async {
    try {
      final url = status.isEmpty
          ? '$baseUrl/secretary.php?mobile=${Uri.encodeComponent(mobile)}'
          : '$baseUrl/secretary.php?mobile=${Uri.encodeComponent(mobile)}&status=${Uri.encodeComponent(status)}';
      final res = await http
          .get(Uri.parse(url), headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return {
          'success': data['success'] == true,
          'requests': (data['requests'] as List? ?? [])
              .map((e) => LetterRequest.fromJson(e))
              .toList(),
          'counts': data['counts'] ?? {},
          'total': data['total'] ?? 0,
        };
      }
    } catch (_) {}
    return {
      'success': false,
      'requests': <LetterRequest>[],
      'counts': {},
      'total': 0
    };
  }

  static Future<Map<String, dynamic>> updateLetterStatus(
      {required String mobile,
      required int requestId,
      required String status,
      String note = ''}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/secretary.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'mobile': mobile,
                'request_id': requestId,
                'status': status,
                'admin_note': note
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Sermons ───────────────────────────────────────────────────────────────
  static Future<List<Sermon>> getSermons() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/sermons.php'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => Sermon.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> postSermon(
      {required String mobile,
      required String title,
      required String content,
      required String scripture,
      String type = 'Sermon'}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/sermons.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'mobile': mobile,
                'title': title,
                'content': content,
                'scripture': scripture,
                'type': type
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteSermon(
      {required String mobile, required int sermonId}) async {
    try {
      final req = http.Request('DELETE', Uri.parse('$baseUrl/sermons.php'));
      req.headers.addAll(await _authHeaders());
      req.body = jsonEncode({'mobile': mobile, 'sermon_id': sermonId});
      final streamed = await req.send().timeout(_timeout);
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Family Groups ──────────────────────────────────────────────────────────
  static Future<List<FamilyGroup>> getFamilyGroups(
      {required String mobile, required bool viewAll}) async {
    try {
      final res = await http
          .get(
              Uri.parse(
                  '$baseUrl/family_groups.php?mobile=$mobile&view_all=${viewAll ? 1 : 0}'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => FamilyGroup.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> createFamilyGroup(
      {required String name, required String createdBy}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_groups.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'action': 'create', 'name': name, 'created_by': createdBy}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteFamilyGroup(
      {required int groupId}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_groups.php'),
              headers: await _authHeaders(),
              body: jsonEncode({'action': 'delete', 'group_id': groupId}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> addFamilyGroupMember({
    required int groupId,
    required String mobile,
    required String relationship,
    String groupRole = 'member',
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_groups.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'add_member',
                'group_id': groupId,
                'mobile': mobile,
                'relationship': relationship,
                'group_role': groupRole,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> removeFamilyGroupMember(
      {required int groupId, required String mobile}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_groups.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'remove_member',
                'group_id': groupId,
                'mobile': mobile
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> updateFamilyGroupMemberRole({
    required int groupId,
    required String mobile,
    required String groupRole,
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_groups.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'update_member_role',
                'group_id': groupId,
                'mobile': mobile,
                'group_role': groupRole,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Family Chat ───────────────────────────────────────────────────────────
  static Future<List<ChatMessage>> getFamilyChat(
      {required int groupId}) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/family_chat.php?group_id=$groupId'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => ChatMessage.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> sendFamilyChat(
      {required int groupId,
      required String senderMobile,
      required String message}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_chat.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'group_id': groupId,
                'sender_mobile': senderMobile,
                'message': message
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Family Schedule ───────────────────────────────────────────────────────
  static Future<List<FamilySchedule>> getFamilySchedules(
      {required int groupId}) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/family_schedule.php?group_id=$groupId'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => FamilySchedule.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> addFamilySchedule({
    required int groupId,
    required String title,
    required String type,
    required String frequency,
    required String scheduledAt,
    required String notes,
    required String createdBy,
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/family_schedule.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'add',
                'group_id': groupId,
                'title': title,
                'type': type,
                'frequency': frequency,
                'scheduled_at': scheduledAt,
                'notes': notes,
                'created_by': createdBy
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteFamilySchedule(int id,
      {required String mobile, required int groupId}) async {
    try {
      final req =
          http.Request('DELETE', Uri.parse('$baseUrl/family_schedule.php'));
      req.headers.addAll(await _authHeaders());
      req.body = jsonEncode({'id': id, 'mobile': mobile, 'group_id': groupId});
      final streamed = await req.send().timeout(_timeout);
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Group Categories ──────────────────────────────────────────────────────
  static Future<List<GroupCategory>> getGroupCategories(
      {required String mobile, required bool viewAll}) async {
    try {
      final res = await http
          .get(
              Uri.parse(
                  '$baseUrl/group_categories.php?mobile=$mobile&view_all=${viewAll ? 1 : 0}'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => GroupCategory.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> createGroupCategory({
    required String name,
    required String description,
    required String createdBy,
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'create',
                'name': name,
                'description': description,
                'created_by': createdBy
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> editGroupCategory({
    required int id,
    required String name,
    required String description,
    String mobile = '',
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'edit',
                'id': id,
                'name': name,
                'description': description,
                'mobile': mobile,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteGroupCategory(int id,
      {String mobile = ''}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'action': 'delete', 'id': id, 'mobile': mobile}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Subgroups ─────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createSubgroup({
    required int categoryId,
    required String name,
    required String description,
    required String createdBy,
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'create_subgroup',
                'category_id': categoryId,
                'name': name,
                'description': description,
                'created_by': createdBy
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> editSubgroup({
    required int id,
    required String name,
    required String description,
    String mobile = '',
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'edit_subgroup',
                'id': id,
                'name': name,
                'description': description,
                'mobile': mobile,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteSubgroup(int id,
      {String mobile = ''}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'action': 'delete_subgroup', 'id': id, 'mobile': mobile}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> addSubgroupMember({
    required int subgroupId,
    required String mobile,
    String groupRole = 'member',
    String createdBy = '',
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'add_member',
                'subgroup_id': subgroupId,
                'member_mobile': mobile,
                'group_role': groupRole,
                'created_by': createdBy,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> removeSubgroupMember({
    required int subgroupId,
    required String mobile,
    String createdBy = '',
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/group_categories.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'remove_member',
                'subgroup_id': subgroupId,
                'member_mobile': mobile,
                'created_by': createdBy,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Subgroup?> getSubgroupDetail(int subgroupId) async {
    try {
      final cats = await getGroupCategories(mobile: '', viewAll: true);
      for (final cat in cats) {
        for (final sub in cat.subgroups) {
          if (sub.id == subgroupId) return sub;
        }
      }
    } catch (_) {}
    return null;
  }

  // ── Subgroup Chat ─────────────────────────────────────────────────────────
  static Future<List<ChatMessage>> getSubgroupChat(
      {required int subgroupId}) async {
    try {
      final res = await http
          .get(
              Uri.parse(
                  '$baseUrl/subgroup_chat.php?subgroup_id=$subgroupId'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((m) => ChatMessage.fromJson(m)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> sendSubgroupChat({
    required int subgroupId,
    required String senderMobile,
    required String message,
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/subgroup_chat.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'subgroup_id': subgroupId,
                'sender_mobile': senderMobile,
                'message': message,
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['success'] == true;
      }
    } catch (_) {}
    return false;
  }

  // ── Church Accounts ───────────────────────────────────────────────────────
  static Future<List<ChurchAccount>> getChurchAccounts() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/church_accounts.php'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => ChurchAccount.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> addChurchAccount({
    required String mobile,
    required String bankName,
    required String accountName,
    required String accountNumber,
    required String mobileMoney,
    required String notes,
  }) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/church_accounts.php'),
              headers: await _authHeaders(),
              body: jsonEncode({
                'action': 'add',
                'mobile': mobile,
                'bank_name': bankName,
                'account_name': accountName,
                'account_number': accountNumber,
                'mobile_money': mobileMoney,
                'notes': notes
              }))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  static Future<Map<String, dynamic>> deleteChurchAccount(
      {required String mobile, required int id}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/church_accounts.php'),
              headers: await _authHeaders(),
              body: jsonEncode(
                  {'action': 'delete', 'mobile': mobile, 'id': id}))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    return {'success': false, 'message': 'Connection error'};
  }

  // ── Notifications ─────────────────────────────────────────────────────────
  static Future<List<AppNotification>> getNotifications(
      {required String mobile}) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/notifications.php?mobile=$mobile'),
              headers: await _authHeaders())
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => AppNotification.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ── FCM Token ─────────────────────────────────────────────────────────────
  static Future<void> saveFcmToken(
      {required String mobile, required String token}) async {
    try {
      await http
          .post(Uri.parse('$baseUrl/fcm_token.php'),
              headers: await _authHeaders(),
              body: jsonEncode({'mobile': mobile, 'token': token}))
          .timeout(_timeout);
    } catch (_) {}
  }

  // ── Mock fallback data ────────────────────────────────────────────────────
  static List<ChurchEvent> _mockEvents() => [
        ChurchEvent(
            id: 1,
            title: 'Sunday Prayer Service',
            date: '2026-05-25',
            content:
                'Join us every Sunday for a powerful prayer and worship service.'),
        ChurchEvent(
            id: 2,
            title: 'Youth Fellowship Night',
            date: '2026-05-28',
            content:
                'A special evening for youth members to gather and grow in faith.'),
      ];

  static List<Announcement> _mockAnnouncements() => [
        Announcement(
            id: 1,
            title: 'Payment Notice',
            content: 'ALL FEES SHOULD BE PAID THROUGH THE ACCOUNTS GIVEN.',
            times: '2026-05-01'),
      ];

  static List<BankAccount> _mockAccounts() => [
        BankAccount(
            id: 1,
            bankName: 'Commercial Bank of Ethiopia',
            accountNumber: '1000123456789',
            branch: 'Hawassa Tabor'),
        BankAccount(
            id: 2,
            bankName: 'Telebirr',
            accountNumber: '0912345678',
            branch: 'Hawassa'),
      ];
}