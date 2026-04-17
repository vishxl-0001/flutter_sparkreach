import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin_panel/screens/admin_dashboard_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/booking/screens/booking_detail_screen.dart';
import '../../features/booking/screens/booking_history_screen.dart';
import '../../features/booking/screens/booking_new_screen.dart';
import '../../features/host_dashboard/screens/add_station_screen.dart';
import '../../features/host_dashboard/screens/host_dashboard_screen.dart';
import '../../features/map_discovery/screens/map_discovery_screen.dart';
import '../shell/app_shell.dart';
import '../../features/auth/models/user_model.dart';
import '../../features/profile/screens/profile_screen.dart';

// ─── Route Names ──────────────────────────────────────────────────────────────

class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';

  // Rider shell routes
  static const riderMap = '/app/map';
  static const bookingDetail = '/app/booking/:id';
  static const bookingHistory = '/app/bookings';
  static const profile = '/app/profile';

  // Host standalone routes (NO rider shell/bottom nav)
  static const hostDashboard = '/host';
  static const addStation = '/host/add-station';
  static const editStation = '/host/edit-station/:id';

  // Admin standalone routes (NO rider shell/bottom nav)
  static const adminDashboard = '/admin';
}

// ─── Router ───────────────────────────────────────────────────────────────────

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    refreshListenable: _AuthStateListenable(ref),
    redirect: (context, state) {
      final auth = ref.read(authNotifierProvider);
      final loc = state.matchedLocation;

      final isOnSplash = loc == AppRoutes.splash;
      final isOnAuth = loc == AppRoutes.login || loc == AppRoutes.register;

      // Still initialising — hold on splash
      if (auth.status == AuthStatus.initial ||
          auth.status == AuthStatus.loading) {
        return isOnSplash ? null : AppRoutes.splash;
      }

      // Not logged in → send to login
      if (auth.status == AuthStatus.unauthenticated || !auth.isAuthenticated) {
        return isOnAuth ? null : AppRoutes.login;
      }

      // ── Logged in ──────────────────────────────────────────────────────────

      // After splash / auth screens → route by role
      if (isOnSplash || isOnAuth) {
        final user = auth.user!;
        if (user.isAdmin) return AppRoutes.adminDashboard;
        if (user.role == UserRole.host) return AppRoutes.hostDashboard;
        return AppRoutes.riderMap;
      }

      // Guard: only admin can access /admin/*
      if (loc.startsWith('/admin')) {
        if (auth.user?.role != UserRole.admin) return AppRoutes.riderMap;
      }

      // Guard: only host (or admin) can access /host/*
      if (loc.startsWith('/host')) {
        final role = auth.user?.role;
        if (role != UserRole.host && role != UserRole.admin) {
          return AppRoutes.riderMap;
        }
      }

      // Guard: only rider can access /app/* shell routes
      if (loc.startsWith('/app')) {
        final role = auth.user?.role;
        if (role == UserRole.admin) return AppRoutes.adminDashboard;
        if (role == UserRole.host) return AppRoutes.hostDashboard;
      }

      return null;
    },
    routes: [
      // ── Public ──────────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        builder: (ctx, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (ctx, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (ctx, state) => const RegisterScreen(),
      ),

      // ── Admin standalone (own bottom nav inside AdminDashboardScreen) ───────
      GoRoute(
        path: AppRoutes.adminDashboard,
        builder: (ctx, state) => const AdminDashboardScreen(),
      ),

      // ── Host standalone (own bottom nav inside HostDashboardScreen) ─────────
      GoRoute(
        path: AppRoutes.hostDashboard,
        builder: (ctx, state) => const HostDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.addStation,
        builder: (ctx, state) => const AddStationScreen(),
      ),
      GoRoute(
        path: '/host/edit-station/:id',
        builder: (ctx, state) {
          final id = state.pathParameters['id']!;
          // Replace with your EditStationScreen when ready
          return const AddStationScreen();
        },
      ),

      // ── Rider shell (MapDiscovery, Bookings, Profile share bottom nav) ──────
      ShellRoute(
        builder: (ctx, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.riderMap,
            builder: (ctx, state) => const MapDiscoveryScreen(),
          ),
          GoRoute(
            path: AppRoutes.bookingHistory,
            builder: (ctx, state) => const BookingHistoryScreen(),
          ),
          GoRoute(
            path: '/app/booking/:id',
            builder: (ctx, state) {
              final id = state.pathParameters['id']!;
              return BookingDetailScreen(bookingId: id);
            },
          ),
          GoRoute(
            path: '/app/booking/new',
            builder: (context, state) {
              final stationId = state.uri.queryParameters['stationId']!;
              return BookingNewScreen(stationId: stationId);
            },
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (ctx, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (ctx, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Page not found: ${state.error}'),
            TextButton(
              onPressed: () => ctx.go(AppRoutes.riderMap),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
});

// ─── Auth State Listenable ────────────────────────────────────────────────────

class _AuthStateListenable extends ChangeNotifier {
  final Ref _ref;

  _AuthStateListenable(this._ref) {
    _ref.listen(authNotifierProvider, (_, __) => notifyListeners());
  }
}
