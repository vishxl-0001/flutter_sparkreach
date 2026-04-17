import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/spark_button.dart';
import '../models/booking.dart';
import '../providers/booking_provider.dart';

class BookingDetailScreen extends ConsumerStatefulWidget {
  final String bookingId;

  const BookingDetailScreen({super.key, required this.bookingId});

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _revealController;
  late Animation<double> _revealAnimation;
  bool _locationRevealed = false;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _revealAnimation = CurvedAnimation(
      parent: _revealController,
      curve: Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  void _triggerLocationReveal() {
    if (!_locationRevealed) {
      setState(() => _locationRevealed = true);
      _revealController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingNotifierProvider);

    // ✅ SAFE VERSION: Prevents crash if both currentBooking and firstWhere fail
    Booking? booking;

    final state = bookingState;

    if (state.currentBooking != null &&
        state.currentBooking!.id == widget.bookingId) {
      booking = state.currentBooking;
    } else {
      try {
        booking = state.userBookings.firstWhere(
          (b) => b.id == widget.bookingId,
        );
      } catch (_) {
        booking = null;
      }
    }

    if (booking == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Auto-reveal when confirmed
    if (booking.isConfirmed && booking.hasExactLocation) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _triggerLocationReveal());
    }

    return Scaffold(
      backgroundColor: AppTheme.darkSlate,
      appBar: AppBar(
        backgroundColor: AppTheme.darkSurface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Booking Details',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
              ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: _BookingStatusChip(status: booking.status),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Location Map (reveals exact on confirmation) ──────────────
            _LocationSection(
              booking: booking,
              revealAnimation: _revealAnimation,
              isRevealed: _locationRevealed,
            ),

            const SizedBox(height: 20),

            // ── Booking Summary ───────────────────────────────────────────
            _BookingSummaryCard(booking: booking),

            const SizedBox(height: 20),

            // ── Payment Section ───────────────────────────────────────────
            if (booking.status == BookingStatus.pending)
              _PaymentSection(booking: booking),

            if (booking.isConfirmed) ...[
              const SizedBox(height: 8),
              _ConfirmedBanner(booking: booking),
            ],

            const SizedBox(height: 20),

            // ── Action Buttons ────────────────────────────────────────────
            if (booking.status == BookingStatus.pending)
              OutlinedButton(
                onPressed: () {
                  ref
                      .read(bookingNotifierProvider.notifier)
                      .cancelBooking(booking!.id);
                  context.pop();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  side: const BorderSide(color: AppTheme.errorRed),
                  minimumSize: const Size(double.infinity, 52),
                ),
                child: const Text('Cancel Booking'),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Location Section ─────────────────────────────────────────────────────────

class _LocationSection extends StatelessWidget {
  final Booking booking;
  final Animation<double> revealAnimation;
  final bool isRevealed;

  const _LocationSection({
    required this.booking,
    required this.revealAnimation,
    required this.isRevealed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isRevealed ? AppTheme.primaryGreen : AppTheme.darkBorder,
          width: isRevealed ? 2 : 1,
        ),
        boxShadow: isRevealed
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withOpacity(0.2),
                  blurRadius: 20,
                  spreadRadius: 2,
                )
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Map
          FlutterMap(
            options: MapOptions(
              initialCenter: booking.hasExactLocation && isRevealed
                  ? LatLng(
                      booking.exactLat ?? 19.0,
                      booking.exactLng ?? 72.0,
                    )
                  : const LatLng(19.0596, 72.8295),
              initialZoom: booking.hasExactLocation && isRevealed ? 16 : 13,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.sparkreach.app',
                tileBuilder: (ctx, tile, _) => ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
                    -0.7,
                    0,
                    0,
                    0,
                    255,
                    0,
                    -0.7,
                    0,
                    0,
                    255,
                    0,
                    0,
                    -0.7,
                    0,
                    255,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  child: tile,
                ),
              ),
              if (booking.hasExactLocation && isRevealed)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(booking.exactLat!, booking.exactLng!),
                      width: 56,
                      height: 56,
                      child: ScaleTransition(
                        scale: revealAnimation,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryGreen.withOpacity(0.5),
                                blurRadius: 16,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.ev_station,
                            color: AppTheme.darkSlate,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Privacy overlay (before confirmation)
          if (!isRevealed)
            Container(
              decoration: BoxDecoration(
                color: AppTheme.darkSlate.withOpacity(0.85),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.darkCard,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.darkBorder),
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        color: AppTheme.textSecondary,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Exact location locked',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppTheme.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complete payment to reveal',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ),

          // Revealed address overlay
          if (isRevealed && booking.exactAddress != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: revealAnimation,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppTheme.darkSlate.withOpacity(0.95)
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppTheme.primaryGreen, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          booking.exactAddress!,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.textPrimary,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Booking Summary Card ─────────────────────────────────────────────────────

class _BookingSummaryCard extends StatelessWidget {
  final Booking booking;
  const _BookingSummaryCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, d MMM yyyy');
    final timeFormat = DateFormat('hh:mm a');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session Details',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary,
                ),
          ),
          const SizedBox(height: 16),
          _DetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Date',
            value: dateFormat.format(booking.scheduledStart),
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.access_time_outlined,
            label: 'Time',
            value:
                '${timeFormat.format(booking.scheduledStart)} – ${timeFormat.format(booking.scheduledEnd)}',
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.bolt_outlined,
            label: 'Estimated Energy',
            value: '${booking.estimatedKwh.toStringAsFixed(1)} kWh',
          ),
          const SizedBox(height: 16),
          const Divider(color: AppTheme.darkBorder),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Amount',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              ShaderMask(
                shaderCallback: (bounds) =>
                    SparkGradients.primaryGradient.createShader(bounds),
                child: Text(
                  '₹${booking.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Payment Section ──────────────────────────────────────────────────────────

class _PaymentSection extends ConsumerWidget {
  final Booking booking;
  const _PaymentSection({required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingState = ref.watch(bookingNotifierProvider);
    final isProcessing =
        bookingState.flowStatus == BookingFlowStatus.processingPayment ||
            bookingState.flowStatus == BookingFlowStatus.awaitingPayment;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.textPrimary,
              ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.shield_outlined, color: AppTheme.primaryGreen),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Secure payment powered by Razorpay. Exact location unlocked instantly after payment.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.primaryGreen,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SparkButton(
          label: 'Pay ₹${booking.totalAmount.toStringAsFixed(2)}',
          isLoading: isProcessing,
          onPressed: isProcessing
              ? null
              : () {
                  ref
                      .read(bookingNotifierProvider.notifier)
                      .initiatePayment(booking);
                },
          gradient: SparkGradients.primaryGradient,
          icon: Icons.lock_open_outlined,
        ),
      ],
    );
  }
}

// ─── Confirmed Banner ─────────────────────────────────────────────────────────

class _ConfirmedBanner extends StatelessWidget {
  final Booking booking;
  const _ConfirmedBanner({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: SparkGradients.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppTheme.darkSlate, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Booking Confirmed!',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.darkSlate,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  'Exact location is now visible on the map above.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.darkSlate.withOpacity(0.8),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.textSecondary, size: 18),
        const SizedBox(width: 12),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ),
        const Spacer(),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _BookingStatusChip extends StatelessWidget {
  final BookingStatus status;
  const _BookingStatusChip({required this.status});

  Color get _color {
    switch (status) {
      case BookingStatus.confirmed:
      case BookingStatus.active:
        return AppTheme.primaryGreen;
      case BookingStatus.completed:
        return AppTheme.electricBlue;
      case BookingStatus.cancelled:
      case BookingStatus.expired:
        return AppTheme.errorRed;
      default:
        return AppTheme.warningAmber;
    }
  }

  String get _label {
    switch (status) {
      case BookingStatus.pending:
        return 'Pending';
      case BookingStatus.confirmed:
        return 'Confirmed';
      case BookingStatus.active:
        return 'Active';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.expired:
        return 'Expired';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withOpacity(0.4)),
      ),
      child: Text(
        _label,
        style:
            TextStyle(color: _color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
