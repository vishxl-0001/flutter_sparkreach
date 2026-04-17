import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/models/user_model.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../routing/app_router.dart';
import '../theme/app_theme.dart';

// AppShell is ONLY for RIDER routes (/app/*)
// Host and Admin have their own standalone screens with built-in bottom navs.

class AppShell extends ConsumerWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isToggling = ref.watch(roleNotifierProvider).isToggling;

    return Scaffold(
      backgroundColor: AppTheme.darkSlate,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: isToggling
            ? const _RoleToggleOverlay(targetRole: UserRole.rider)
            : child,
      ),
      bottomNavigationBar: _RiderBottomNav(),
    );
  }
}

// ─── Rider Bottom Nav ─────────────────────────────────────────────────────────

class _RiderBottomNav extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final user = ref.watch(currentUserProvider);

    int currentIndex = 0;
    if (location.startsWith('/app/bookings')) currentIndex = 1;
    if (location.startsWith('/app/profile')) currentIndex = 2;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.darkCard,
        border:
            Border(top: BorderSide(color: AppTheme.darkBorder, width: 0.5)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Show "Switch to Host Mode" banner only if this rider also has a host account
            if (user?.canActAsHost == true) _HostModeBanner(ref: ref),

            SizedBox(
              height: 64,
              child: Row(
                children: [
                  _NavItem(
                    icon: Icons.map_outlined,
                    activeIcon: Icons.map,
                    label: 'Discover',
                    isActive: currentIndex == 0,
                    onTap: () => context.go(AppRoutes.riderMap),
                  ),
                  _NavItem(
                    icon: Icons.bolt_outlined,
                    activeIcon: Icons.bolt,
                    label: 'Bookings',
                    isActive: currentIndex == 1,
                    onTap: () => context.go(AppRoutes.bookingHistory),
                  ),
                  _NavItem(
                    icon: Icons.person_outline,
                    activeIcon: Icons.person,
                    label: 'Profile',
                    isActive: currentIndex == 2,
                    onTap: () => context.go(AppRoutes.profile),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Nav Item ─────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: isActive
                    ? AppTheme.primaryGreen.withOpacity(0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                size: 22,
                color: isActive
                    ? AppTheme.primaryGreen
                    : AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive
                    ? AppTheme.primaryGreen
                    : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Host Mode Banner ─────────────────────────────────────────────────────────

class _HostModeBanner extends StatelessWidget {
  final WidgetRef ref;
  const _HostModeBanner({required this.ref});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        ref.read(roleNotifierProvider.notifier).toggleToHost();
        context.go(AppRoutes.hostDashboard);
      },
      child: Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: const BoxDecoration(
          gradient: AppTheme.tealGradient,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.ev_station,
                color: Colors.white, size: 15),
            const SizedBox(width: 8),
            Text(
              'Switch to Host Mode',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios,
                color: Colors.white, size: 11),
          ],
        ),
      ),
    );
  }
}

// ─── Role Toggle Overlay ──────────────────────────────────────────────────────

class _RoleToggleOverlay extends StatefulWidget {
  final UserRole targetRole;
  const _RoleToggleOverlay({required this.targetRole});

  @override
  State<_RoleToggleOverlay> createState() => _RoleToggleOverlayState();
}

class _RoleToggleOverlayState extends State<_RoleToggleOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _scaleAnim =
        CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.darkSlate,
      child: Center(
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppTheme.primaryGreen, width: 2),
                ),
                child: const Icon(Icons.electric_car,
                    size: 46, color: AppTheme.primaryGreen),
              ),
              const SizedBox(height: 16),
              const Text(
                'Switching to Rider Mode',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}