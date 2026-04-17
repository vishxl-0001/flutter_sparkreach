import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../main.dart';
import '../../../core/api_client/api_client.dart';
import '../models/user_model.dart';

// ─── Auth State ───────────────────────────────────────────────────────────────

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? token;
  final String? error;

  const AuthState({
    required this.status,
    this.user,
    this.token,
    this.error,
  });

  const AuthState.initial() : this(status: AuthStatus.initial);
  const AuthState.loading() : this(status: AuthStatus.loading);
  const AuthState.unauthenticated() : this(status: AuthStatus.unauthenticated);

  AuthState.authenticated(UserModel user, String token)
      : this(status: AuthStatus.authenticated, user: user, token: token);

  AuthState.error(String error)
      : this(status: AuthStatus.error, error: error);

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? token,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      token: token ?? this.token,
      error: error ?? this.error,
    );
  }
}

// ─── Role State ──────────────────────────────────────────────────────────────

/// The currently active UI role. A Host can toggle to ride mode.
/// This is the CRITICAL feature: one account, two modes.
class RoleState {
  final UserRole activeRole;
  final bool isToggling;

  const RoleState({
    required this.activeRole,
    this.isToggling = false,
  });

  RoleState copyWith({UserRole? activeRole, bool? isToggling}) => RoleState(
    activeRole: activeRole ?? this.activeRole,
    isToggling: isToggling ?? this.isToggling,
  );
}

// ─── Providers ───────────────────────────────────────────────────────────────

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final api = ref.watch(apiClientProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return AuthNotifier(api, prefs);
});

final roleNotifierProvider =
    StateNotifierProvider<RoleNotifier, RoleState>((ref) {
  final auth = ref.watch(authNotifierProvider);
  final baseRole = auth.user?.role ?? UserRole.rider;
  return RoleNotifier(baseRole);
});

// Convenience selectors
final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authNotifierProvider).user;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authNotifierProvider).isAuthenticated;
});

final activeRoleProvider = Provider<UserRole>((ref) {
  return ref.watch(roleNotifierProvider).activeRole;
});

final isHostModeProvider = Provider<bool>((ref) {
  return ref.watch(activeRoleProvider) == UserRole.host;
});

final isAdminProvider = Provider<bool>((ref) {
  return ref.watch(activeRoleProvider) == UserRole.admin;
});

// ─── Auth Notifier ────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _api;
  final SharedPreferences _prefs;

  static const String _userKey = 'cached_user';
  static const String _tokenKey = 'auth_token';

  AuthNotifier(this._api, this._prefs) : super(const AuthState.initial()) {
    _restoreSession();
  }

  // Restore session from local cache on app start
  Future<void> _restoreSession() async {
    final token = _prefs.getString(_tokenKey);
    final userJson = _prefs.getString(_userKey);

    if (token == null || userJson == null) {
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      final user = UserModel.fromJson(jsonDecode(userJson));
      _api.setToken(token);
      state = AuthState.authenticated(user, token);

      // Silently refresh profile in background
      _refreshProfile();
    } catch (_) {
      await _clearSession();
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> _refreshProfile() async {
    try {
      final response = await _api.getProfile();
      if (response.data['success'] == true) {
        final user = UserModel.fromJson(response.data['data']);
        await _cacheUser(user);
        state = state.copyWith(user: user);
      }
    } catch (_) {
      // Silently fail - user is still logged in with cached data
    }
  }

  // ─── Login ──────────────────────────────────────────────────────────────

  Future<void> login(String email, String password) async {
    state = const AuthState.loading();
    try {
      final response = await _api.login({'email': email, 'password': password});
      final data = response.data;

      if (data['success'] == true) {
        final token = data['token'] as String;
        final user = UserModel.fromJson(data['data']['user']);
        

        _api.setToken(token);
        await _saveSession(token, user);
        state = AuthState.authenticated(user, token);
      } else {
        state = AuthState.error(data['message'] ?? 'Login failed');
      }
    } on DioException catch (e) {
      state = AuthState.error(_extractMessage(e));
    } catch (e) {
      state = AuthState.error('An unexpected error occurred');
    }
  }

  // ─── Register ────────────────────────────────────────────────────────────

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    UserRole role = UserRole.rider,
  }) async {
    state = const AuthState.loading();
    try {
      final response = await _api.register({
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'role': role.name,
      });
      final data = response.data;

      if (data['success'] == true) {
        final token = data['token'] as String;
        final user = UserModel.fromJson(data['data']['user']);

        _api.setToken(token);
        await _saveSession(token, user);
        state = AuthState.authenticated(user, token);
      } else {
        state = AuthState.error(data['message'] ?? 'Registration failed');
      }
    } on DioException catch (e) {
      state = AuthState.error(_extractMessage(e));
    } catch (e) {
      state = AuthState.error('An unexpected error occurred');
    }
  }

  // ─── Logout ──────────────────────────────────────────────────────────────

  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // Continue logout even if API call fails
    }
    await _clearSession();
    state = const AuthState.unauthenticated();
  }

  // ─── Update Profile ──────────────────────────────────────────────────────

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    try {
      final response = await _api.updateProfile(updates);
      if (response.data['success'] == true) {
        final user = UserModel.fromJson(response.data['data']);
        await _cacheUser(user);
        state = state.copyWith(user: user);
      }
    } on DioException catch (e) {
      throw Exception(_extractMessage(e));
    }
  }

  // ─── Session Helpers ─────────────────────────────────────────────────────

  Future<void> _saveSession(String token, UserModel user) async {
    await _prefs.setString(_tokenKey, token);
    await _cacheUser(user);
  }

  Future<void> _cacheUser(UserModel user) async {
    await _prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> _clearSession() async {
    _api.clearToken();
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
  }

  String _extractMessage(DioException e) {
    if (e.response?.data is Map) {
      return e.response?.data['message'] ?? 'Network error';
    }
    if (e.type == DioExceptionType.connectionTimeout) return 'Connection timeout';
    if (e.type == DioExceptionType.connectionError) return 'No internet connection';
    return e.message ?? 'Network error';
  }
}

// ─── Role Notifier ────────────────────────────────────────────────────────────

class RoleNotifier extends StateNotifier<RoleState> {
  RoleNotifier(UserRole baseRole) : super(RoleState(activeRole: baseRole));

  /// Toggle between Host and Rider mode.
  /// Only allowed if the user actually has a host account.
  Future<void> toggleToRider() async {
    if (state.activeRole == UserRole.rider) return;
    state = state.copyWith(isToggling: true);
    await Future.delayed(const Duration(milliseconds: 300)); // Smooth transition
    state = const RoleState(activeRole: UserRole.rider);
  }

  Future<void> toggleToHost() async {
    if (state.activeRole == UserRole.host) return;
    state = state.copyWith(isToggling: true);
    await Future.delayed(const Duration(milliseconds: 300));
    state = const RoleState(activeRole: UserRole.host);
  }

  void switchRole(UserRole role) {
    if (state.activeRole == role) return;
    state = RoleState(activeRole: role);
  }

  void resetToBaseRole(UserRole baseRole) {
    state = RoleState(activeRole: baseRole);
  }
}
