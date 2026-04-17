import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
import '../models/booking.dart';
import '../providers/booking_provider.dart';

class BookingHistoryScreen extends ConsumerStatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  ConsumerState<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends ConsumerState<BookingHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    ref.read(bookingNotifierProvider.notifier).loadUserBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingNotifierProvider);
    final bookings = bookingState.userBookings;

    final activeBookings = bookings
        .where((b) => b.status == BookingStatus.pending || b.status == BookingStatus.confirmed || b.status == BookingStatus.active)
        .toList();
    final completedBookings = bookings.where((b) => b.status == BookingStatus.completed).toList();
    final cancelledBookings = bookings
        .where((b) => b.status == BookingStatus.cancelled || b.status == BookingStatus.expired)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.darkSlate,
      appBar: AppBar(
        backgroundColor: AppTheme.darkSurface,
        title: Text(
          'My Bookings',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.textPrimary),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryGreen,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primaryGreen,
          tabs: [
            Tab(text: 'Active (${activeBookings.length})'),
            Tab(text: 'Completed (${completedBookings.length})'),
            const Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: bookingState.isLoading
          ? _LoadingShimmer()
          : TabBarView(
              controller: _tabController,
              children: [
                _BookingList(bookings: activeBookings, emptyMessage: 'No active bookings'),
                _BookingList(bookings: completedBookings, emptyMessage: 'No completed bookings yet'),
                _BookingList(bookings: cancelledBookings, emptyMessage: 'No cancelled bookings'),
              ],
            ),
    );
  }
}

class _BookingList extends StatelessWidget {
  final List<Booking> bookings;
  final String emptyMessage;

  const _BookingList({required this.bookings, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bolt_outlined, size: 64, color: AppTheme.darkBorder),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryGreen,
      backgroundColor: AppTheme.darkCard,
      onRefresh: () async {},
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _BookingCard(booking: bookings[index]),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  const _BookingCard({required this.booking});

  Color get _statusColor {
    switch (booking.status) {
      case BookingStatus.confirmed:
      case BookingStatus.active: return AppTheme.primaryGreen;
      case BookingStatus.completed: return AppTheme.electricBlue;
      case BookingStatus.cancelled:
      case BookingStatus.expired: return AppTheme.errorRed;
      default: return AppTheme.warningAmber;
    }
  }

  String get _statusLabel {
    switch (booking.status) {
      case BookingStatus.pending: return 'Awaiting Payment';
      case BookingStatus.confirmed: return 'Confirmed';
      case BookingStatus.active: return 'Charging';
      case BookingStatus.completed: return 'Completed';
      case BookingStatus.cancelled: return 'Cancelled';
      case BookingStatus.expired: return 'Expired';
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM, hh:mm a');

    return GestureDetector(
      onTap: () => context.push('/app/booking/${booking.id}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.darkBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.ev_station, color: _statusColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Station #${booking.stationId}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        dateFormat.format(booking.scheduledStart),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                      color: _statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: AppTheme.darkBorder, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                _InfoPill(icon: Icons.bolt, label: '${booking.estimatedKwh} kWh'),
                const SizedBox(width: 8),
                _InfoPill(
                  icon: Icons.access_time,
                  label: '${booking.duration.inMinutes} min',
                ),
                const Spacer(),
                ShaderMask(
                  shaderCallback: (b) => SparkGradients.primaryGradient.createShader(b),
                  child: Text(
                    '₹${booking.totalAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            if (booking.status == BookingStatus.pending) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.warningAmber.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.timer_outlined, color: AppTheme.warningAmber, size: 14),
                    SizedBox(width: 6),
                    Text(
                      'Payment pending • Tap to complete',
                      style: TextStyle(color: AppTheme.warningAmber, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppTheme.darkCard,
      highlightColor: AppTheme.darkBorder,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => Container(
          height: 120,
          decoration: BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
