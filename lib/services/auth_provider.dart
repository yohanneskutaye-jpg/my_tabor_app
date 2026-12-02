// ============================================================
// auth_provider.dart — Persists session, auto-restores on launch
// ============================================================
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  Member? _currentMember;
  bool    _isLoading = false;
  String? _error;

  // ── Inactivity timer ───────────────────────────────────────
  // Auto-logout after 30 minutes of no activity
  static const _timeoutDuration = Duration(minutes: 30);
  Timer? _inactivityTimer;

  Member?  get currentMember => _currentMember;
  bool     get isLoading      => _isLoading;
  String?  get error          => _error;
  bool     get isLoggedIn     => _currentMember != null;
  AppRole  get role           => _currentMember?.role ?? AppRole.member;

  // Role convenience getters
  bool get isAdmin            => role.isAdmin;
  bool get isFinance          => role.isFinance;
  bool get isSecretary        => role.isSecretary;
  bool get isReverend         => role.isReverend;
  bool get isElder            => role.isElder;
  bool get isMember           => role.isMember;
  bool get isReverendOrElder  => role.isReverendOrElder;
  bool get canViewAllGroups   => role.canViewAllGroups;
  bool get canSendGroupMsg    => role.canSendGroupMessage;
  bool get canPostSermon      => role.canPostSermon;

  // ── Call this on any user interaction (tap, scroll, type) ──
  void resetInactivityTimer() {
    if (!isLoggedIn) return;
    ApiService.saveLastActive();
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_timeoutDuration, _onInactivityTimeout);
  }

  void _onInactivityTimeout() async {
    await logout();
  }

  void _startInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_timeoutDuration, _onInactivityTimeout);
  }

  void _stopInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
  }

  // ── Called on app start ────────────────────────────────────
  // Restores a saved session if it hasn't actually expired
  // (based on real elapsed time, not just process lifetime),
  // otherwise logs out and shows the login screen.
  Future<void> checkAuth() async {
    _isLoading = true;
    notifyListeners();

    final token = await ApiService.getToken();
    final member = await ApiService.getCachedMember();
    final lastActiveStr = await ApiService.getLastActive();

    if (token.isNotEmpty && member != null) {
      final lastActive =
          lastActiveStr != null ? DateTime.tryParse(lastActiveStr) : null;
      final expired = lastActive == null ||
          DateTime.now().difference(lastActive) > _timeoutDuration;

      if (!expired) {
        _currentMember = member;
        _error = null;
        _startInactivityTimer();
        await ApiService.saveLastActive();
      } else {
        await logout();
      }
    } else {
      _currentMember = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  // ── Login ──────────────────────────────────────────────────
  Future<bool> login(String mobile, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.loginWithError(mobile, password);
    _isLoading = false;

    if (result['success'] == true) {
      _currentMember = result['member'] as Member;
      _error = null;
      notifyListeners();
      await ApiService.saveLastActive();
      _startInactivityTimer();
      return true;
    }

    _error = result['error']?.toString() ?? 'Login failed';
    notifyListeners();
    return false;
  }

  // ── Logout ─────────────────────────────────────────────────
  Future<void> logout() async {
    _stopInactivityTimer();
    await ApiService.logout();
    _currentMember = null;
    _error = null;
    notifyListeners();
  }

  void clearError() { _error = null; notifyListeners(); }

  @override
  void dispose() {
    _stopInactivityTimer();
    super.dispose();
  }
}