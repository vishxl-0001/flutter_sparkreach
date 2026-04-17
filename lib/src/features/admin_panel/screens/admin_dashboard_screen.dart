import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/models/user_model.dart';

// ─── Admin Dashboard (standalone, own bottom nav) ─────────────────────────────

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();

    final pages = [
      _AdminOverviewTab(user: user),
      _AdminApprovalsTab(),
      _AdminUsersTab(),
      _AdminPaymentsTab(),
      _AdminSettingsTab(user: user),
    ];

    return Scaffold(
      backgroundColor: AppTheme.darkSlate,
      body: IndexedStack(
        index: _currentTab,
        children: pages,
      ),
      bottomNavigationBar: _AdminBottomNav(
        currentIndex: _currentTab,
        onTap: (i) => setState(() => _currentTab = i),
      ),
    );
  }
}

// ─── Admin Bottom Nav ─────────────────────────────────────────────────────────

class _AdminBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _AdminBottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const tabs = [
      (Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
      (Icons.check_circle_outline, Icons.check_circle, 'Approvals'),
      (Icons.people_outline, Icons.people, 'Users'),
      (Icons.payments_outlined, Icons.payments, 'Payments'),
      (Icons.settings_outlined, Icons.settings, 'Settings'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.darkCard,
        border: Border(top: BorderSide(color: AppTheme.darkBorder, width: 0.5)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(tabs.length, (i) {
              final (icon, activeIcon, label) = tabs[i];
              final isActive = i == currentIndex;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppTheme.warningAmber.withOpacity(0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              isActive ? activeIcon : icon,
                              size: 22,
                              color: isActive
                                  ? AppTheme.warningAmber
                                  : AppTheme.textSecondary,
                            ),
                            // Pending badge for Approvals tab
                            if (i == 1)
                              Positioned(
                                right: -4,
                                top: -4,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isActive
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isActive
                              ? AppTheme.warningAmber
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ─── Shared Admin Header ──────────────────────────────────────────────────────

class _AdminHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;

  const _AdminHeader({required this.title, this.subtitle, this.actions});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      decoration: const BoxDecoration(
        color: AppTheme.darkCard,
        border:
            Border(bottom: BorderSide(color: AppTheme.darkBorder, width: 0.5)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.warningAmber.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.shield,
                            color: AppTheme.warningAmber, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            if (actions != null) ...actions!,
          ],
        ),
      ),
    );
  }
}

// ─── Shared Stat Card ─────────────────────────────────────────────────────────

class _AdminStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? sub;

  const _AdminStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.darkBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          if (sub != null) ...[
            const SizedBox(height: 4),
            Text(
              sub!,
              style: TextStyle(fontSize: 10, color: color),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _AdminEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String sub;
  final Color color;

  const _AdminEmptyState({
    required this.icon,
    required this.message,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(36),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 1 — OVERVIEW / DASHBOARD
// ═══════════════════════════════════════════════════════════════════════════════

class _AdminOverviewTab extends StatelessWidget {
  final UserModel user;
  const _AdminOverviewTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AdminHeader(
          title: 'Admin Panel',
          subtitle: 'SparkReach control centre',
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppTheme.warningAmber.withOpacity(0.4)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield, color: AppTheme.warningAmber, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'Admin',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.warningAmber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pending approvals alert
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.pending_actions, color: Colors.redAccent, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pending approvals',
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Review charger & KYC requests',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right,
                          color: AppTheme.textSecondary, size: 18),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Platform overview',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: const [
                    _AdminStatCard(
                      label: 'Total Revenue',
                      value: '₹0',
                      icon: Icons.currency_rupee,
                      color: AppTheme.primaryGreen,
                      sub: 'All time',
                    ),
                    _AdminStatCard(
                      label: 'Total Users',
                      value: '0',
                      icon: Icons.people,
                      color: AppTheme.electricBlue,
                    ),
                    _AdminStatCard(
                      label: 'Active Hosts',
                      value: '0',
                      icon: Icons.ev_station,
                      color: AppTheme.primaryTeal,
                    ),
                    _AdminStatCard(
                      label: 'Total Chargers',
                      value: '0',
                      icon: Icons.bolt,
                      color: AppTheme.warningAmber,
                    ),
                    _AdminStatCard(
                      label: 'Bookings Today',
                      value: '0',
                      icon: Icons.calendar_today,
                      color: AppTheme.electricBlue,
                    ),
                    _AdminStatCard(
                      label: 'Pending KYC',
                      value: '0',
                      icon: Icons.pending_actions,
                      color: Colors.redAccent,
                      sub: 'Needs review',
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                const Text(
                  'Recent activity',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                const _AdminEmptyState(
                  icon: Icons.timeline,
                  message: 'No recent activity',
                  sub: 'Platform activity will show here',
                  color: AppTheme.warningAmber,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 2 — APPROVALS
// ═══════════════════════════════════════════════════════════════════════════════

class _AdminApprovalsTab extends StatefulWidget {
  @override
  State<_AdminApprovalsTab> createState() => _AdminApprovalsTabState();
}

class _AdminApprovalsTabState extends State<_AdminApprovalsTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _AdminHeader(
          title: 'Approvals',
          subtitle: 'Review pending chargers & KYC',
        ),
        Container(
          color: AppTheme.darkCard,
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.warningAmber,
            labelColor: AppTheme.warningAmber,
            unselectedLabelColor: AppTheme.textSecondary,
            labelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            tabs: const [
              Tab(text: 'Chargers'),
              Tab(text: 'Host KYC'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [
              // Charger approvals
              _AdminEmptyState(
                icon: Icons.ev_station_outlined,
                message: 'No pending chargers',
                sub: 'New charger submissions will appear here',
                color: AppTheme.primaryTeal,
              ),
              // KYC approvals
              _AdminEmptyState(
                icon: Icons.upload_file_outlined,
                message: 'No pending KYC',
                sub: 'Host document submissions will appear here',
                color: AppTheme.warningAmber,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 3 — USERS
// ═══════════════════════════════════════════════════════════════════════════════

class _AdminUsersTab extends StatefulWidget {
  @override
  State<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<_AdminUsersTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _AdminHeader(title: 'Users', subtitle: 'Manage all platform users'),
        // Search bar
        Container(
          color: AppTheme.darkCard,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
              hintStyle: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary, size: 20),
              filled: true,
              fillColor: AppTheme.darkSlate,
              contentPadding: const EdgeInsets.symmetric(),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.darkBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.darkBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.warningAmber),
              ),
            ),
          ),
        ),
        Container(
          color: AppTheme.darkCard,
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.warningAmber,
            labelColor: AppTheme.warningAmber,
            unselectedLabelColor: AppTheme.textSecondary,
            labelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Riders'),
              Tab(text: 'Hosts'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: List.generate(
              3,
              (_) => const _AdminEmptyState(
                icon: Icons.people_outline,
                message: 'No users found',
                sub: 'Users will appear here once registered',
                color: AppTheme.electricBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 4 — PAYMENTS
// ═══════════════════════════════════════════════════════════════════════════════

class _AdminPaymentsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _AdminHeader(
            title: 'Payments', subtitle: 'Platform revenue & transactions'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Revenue summary card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.warningAmber.withOpacity(0.8),
                        AppTheme.primaryGreen.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Platform Revenue',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '₹0.00',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Across all hosts & bookings',
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: const [
                    _AdminStatCard(
                      label: 'This Month',
                      value: '₹0',
                      icon: Icons.calendar_month,
                      color: AppTheme.primaryGreen,
                    ),
                    _AdminStatCard(
                      label: 'Successful',
                      value: '0',
                      icon: Icons.check_circle_outline,
                      color: AppTheme.primaryTeal,
                    ),
                    _AdminStatCard(
                      label: 'Failed',
                      value: '0',
                      icon: Icons.cancel_outlined,
                      color: Colors.redAccent,
                    ),
                    _AdminStatCard(
                      label: 'Pending',
                      value: '0',
                      icon: Icons.pending_outlined,
                      color: AppTheme.warningAmber,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'All transactions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                const _AdminEmptyState(
                  icon: Icons.receipt_long_outlined,
                  message: 'No transactions yet',
                  sub: 'Payment records will appear here',
                  color: AppTheme.primaryGreen,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 5 — SETTINGS / PROFILE
// ═══════════════════════════════════════════════════════════════════════════════

class _AdminSettingsTab extends ConsumerWidget {
  final UserModel user;
  const _AdminSettingsTab({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        const _AdminHeader(title: 'Settings', subtitle: 'Admin account & platform config'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Admin avatar
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.warningAmber.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                        color: AppTheme.warningAmber.withOpacity(0.4), width: 2),
                  ),
                  child: const Icon(Icons.shield,
                      color: AppTheme.warningAmber, size: 36),
                ),
                const SizedBox(height: 12),
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(
                      fontSize: 14, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.warningAmber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppTheme.warningAmber.withOpacity(0.4)),
                  ),
                  child: const Text(
                    '🛡️ Super Admin',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.warningAmber,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _AdminMenuItem(
                  icon: Icons.person_outline,
                  label: 'Edit Profile',
                  onTap: () {},
                ),
                _AdminMenuItem(
                  icon: Icons.lock_outline,
                  label: 'Change Password',
                  onTap: () {},
                ),
                _AdminMenuItem(
                  icon: Icons.notifications_outlined,
                  label: 'Notifications',
                  onTap: () {},
                ),
                _AdminMenuItem(
                  icon: Icons.tune,
                  label: 'Platform Settings',
                  onTap: () {},
                ),
                _AdminMenuItem(
                  icon: Icons.analytics_outlined,
                  label: 'Export Reports',
                  onTap: () {},
                ),
                const SizedBox(height: 8),
                _AdminMenuItem(
                  icon: Icons.logout,
                  label: 'Logout',
                  color: Colors.red,
                  onTap: () async {
                    await ref.read(authNotifierProvider.notifier).logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _AdminMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.textPrimary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.darkBorder, width: 0.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: c, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: c,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}