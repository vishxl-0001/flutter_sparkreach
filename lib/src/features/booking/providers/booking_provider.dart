import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/api_client/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/booking.dart';

// ─── Booking State ────────────────────────────────────────────────────────────

enum BookingFlowStatus {
  idle,
  creating,
  awaitingPayment,
  processingPayment,
  paymentSuccess,
  paymentFailed,
  confirmed,
  error,
}

class BookingState {
  final BookingFlowStatus flowStatus;
  final Booking? currentBooking;
  final List<Booking> userBookings;
  final String? error;
  final bool isLoading;

  const BookingState({
    this.flowStatus = BookingFlowStatus.idle,
    this.currentBooking,
    this.userBookings = const [],
    this.error,
    this.isLoading = false,
  });

  BookingState copyWith({
    BookingFlowStatus? flowStatus,
    Booking? currentBooking,
    List<Booking>? userBookings,
    String? error,
    bool? isLoading,
  }) =>
      BookingState(
        flowStatus: flowStatus ?? this.flowStatus,
        currentBooking: currentBooking ?? this.currentBooking,
        userBookings: userBookings ?? this.userBookings,
        error: error,
        isLoading: isLoading ?? this.isLoading,
      );
}

// ─── Providers ────────────────────────────────────────────────────────────────

final bookingNotifierProvider =
    StateNotifierProvider<BookingNotifier, BookingState>((ref) {
  final api = ref.watch(apiClientProvider);
  final user = ref.watch(currentUserProvider);
  return BookingNotifier(api, user?.id);
});

final userBookingsProvider = Provider<List<Booking>>((ref) {
  return ref.watch(bookingNotifierProvider).userBookings;
});

final activeBookingProvider = Provider<Booking?>((ref) {
  final bookings = ref.watch(userBookingsProvider);
  try {
    return bookings.firstWhere(
      (b) => b.status == BookingStatus.confirmed || b.status == BookingStatus.active,
    );
  } catch (_) {
    return null;
  }
});

// ─── Booking Notifier ─────────────────────────────────────────────────────────

class BookingNotifier extends StateNotifier<BookingState> {
  final ApiClient _api;
  final String? _userId;
  Razorpay? _razorpay;

  // Callbacks set by UI layer
  void Function(PaymentSuccessResponse)? onPaymentSuccess;
  void Function(PaymentFailureResponse)? onPaymentFailure;
  void Function(ExternalWalletResponse)? onExternalWallet;

  BookingNotifier(this._api, this._userId) : super(const BookingState()) {
    _initRazorpay();
    if (_userId != null) loadUserBookings();
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentFailure);
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  // ─── Create Booking ────────────────────────────────────────────────────────

  Future<Booking?> createBooking({
    required String stationId,
    required String hostId,
    required DateTime scheduledStart,
    required DateTime scheduledEnd,
    required double estimatedKwh,
    required double totalAmount,
  }) async {
    state = state.copyWith(flowStatus: BookingFlowStatus.creating, isLoading: true);

    try {
      final response = await _api.createBooking({
        'station_id': stationId,
        'host_id': hostId,
        'scheduled_start': scheduledStart.toIso8601String(),
        'scheduled_end': scheduledEnd.toIso8601String(),
        'estimated_kwh': estimatedKwh,
        'total_amount': totalAmount,
      });

      if (response.data['success'] == true) {
        final booking = Booking.fromJson(response.data['data']);
        state = state.copyWith(
          currentBooking: booking,
          flowStatus: BookingFlowStatus.awaitingPayment,
          isLoading: false,
        );
        return booking;
      } else {
        state = state.copyWith(
          flowStatus: BookingFlowStatus.error,
          error: response.data['message'] ?? 'Failed to create booking',
          isLoading: false,
        );
        return null;
      }
    } catch (e) {
      // Demo mode: create local booking
      final demoBooking = _createDemoBooking(
        stationId: stationId,
        hostId: hostId,
        scheduledStart: scheduledStart,
        scheduledEnd: scheduledEnd,
        estimatedKwh: estimatedKwh,
        totalAmount: totalAmount,
      );
      state = state.copyWith(
        currentBooking: demoBooking,
        flowStatus: BookingFlowStatus.awaitingPayment,
        isLoading: false,
      );
      return demoBooking;
    }
  }

  // ─── Initiate Payment ──────────────────────────────────────────────────────

  Future<void> initiatePayment(Booking booking) async {
    state = state.copyWith(flowStatus: BookingFlowStatus.awaitingPayment);

    try {
      // Create Razorpay order via backend
      final orderResponse = await _api.createPaymentOrder({
        'booking_id': booking.id,
        'amount': (booking.totalAmount * 100).toInt(), // Razorpay uses paise
        'currency': 'INR',
      });

      // String razorpayOrderId;
      // if (orderResponse.data['success'] == true) {
      //   razorpayOrderId = orderResponse.data['data']['order_id'];
      // } else {
      //   // Demo fallback
      //   razorpayOrderId = 'demo_order_${booking.id}';
      // }

      // final options = {
      //   'key': 'rzp_live_RZfRqaxQo1mJtf', // ← Replace with your Razorpay test key
      //   'amount': (booking.totalAmount * 100).toInt(),
      //   'currency': 'INR',
      //   'order_id': razorpayOrderId,
      //   'name': 'SparkReach',
      //   'description': 'EV Charging Session - ${booking.stationId}',
      //   'image': 'https://via.placeholder.com/150',
      //   'prefill': {
      //     'contact': '9999999999',
      //     'email': 'rider@demo.com',
      //   },
      //   'theme': {'color': '#00E676'},
      //   'modal': {'backdropclose': false},
      // };

      // state = state.copyWith(flowStatus: BookingFlowStatus.awaitingPayment);
      // _razorpay?.open(options);
    } catch (e) {
      // Demo: simulate payment directly
      _simulateDemoPayment(booking);
    }
  }

  // ─── Payment Handlers ──────────────────────────────────────────────────────

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    state = state.copyWith(flowStatus: BookingFlowStatus.processingPayment);

    final booking = state.currentBooking;
    if (booking == null) return;

    try {
      // Verify payment on backend
      await _api.verifyPayment({
        'payment_id': response.paymentId,
        'order_id': response.orderId,
        'signature': response.signature,
        'booking_id': booking.id,
      });

      // Confirm booking - this triggers exact location reveal
      final confirmResponse = await _api.confirmBooking(
        booking.id,
        response.paymentId ?? '',
      );

      if (confirmResponse.data['success'] == true) {
        final confirmedBooking = Booking.fromJson(confirmResponse.data['data']);
        state = state.copyWith(
          currentBooking: confirmedBooking,
          flowStatus: BookingFlowStatus.confirmed,
        );
        _refreshUserBookings();
      }
    } catch (e) {
      // Demo: simulate confirmation with exact location reveal
      final confirmedBooking = booking.copyWith(
        status: BookingStatus.confirmed,
        paymentId: response.paymentId ?? 'demo_pay_${DateTime.now().millisecondsSinceEpoch}',
        exactLat: 19.0550, // Slightly different from approx
        exactLng: 72.8300,
        exactAddress: '14, Linking Road, Bandra West, Mumbai - 400050',
        confirmedAt: DateTime.now(),
      );

      state = state.copyWith(
        currentBooking: confirmedBooking,
        flowStatus: BookingFlowStatus.confirmed,
      );
      _refreshUserBookings();
    }

    onPaymentSuccess?.call(response);
  }

  void _handlePaymentFailure(PaymentFailureResponse response) {
    state = state.copyWith(
      flowStatus: BookingFlowStatus.paymentFailed,
      error: response.message ?? 'Payment failed',
    );
    onPaymentFailure?.call(response);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    onExternalWallet?.call(response);
  }

  // ─── Load Bookings ─────────────────────────────────────────────────────────

  Future<void> loadUserBookings() async {
    state = state.copyWith(isLoading: true);
    try {
      final response = await _api.getUserBookings();
      if (response.data['success'] == true) {
        final List<dynamic> data = response.data['data'];
        final bookings = data.map((e) => Booking.fromJson(e)).toList();
        state = state.copyWith(userBookings: bookings, isLoading: false);
      }
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    try {
      await _api.cancelBooking(bookingId);
      await loadUserBookings();
    } catch (e) {
      state = state.copyWith(error: 'Failed to cancel booking');
    }
  }

  void _refreshUserBookings() {
    loadUserBookings();
  }

  // ─── Demo Helpers ──────────────────────────────────────────────────────────

  Booking _createDemoBooking({
    required String stationId,
    required String hostId,
    required DateTime scheduledStart,
    required DateTime scheduledEnd,
    required double estimatedKwh,
    required double totalAmount,
  }) {
    return Booking(
      id: 'demo_${DateTime.now().millisecondsSinceEpoch}',
      riderId: _userId ?? 'demo_rider',
      hostId: hostId,
      stationId: stationId,
      scheduledStart: scheduledStart,
      scheduledEnd: scheduledEnd,
      estimatedKwh: estimatedKwh,
      totalAmount: totalAmount,
      status: BookingStatus.pending,
      createdAt: DateTime.now(),
    );
  }

  void _simulateDemoPayment(Booking booking) async {
    await Future.delayed(const Duration(seconds: 1));
    final demoPaymentId = 'demo_pay_${DateTime.now().millisecondsSinceEpoch}';
    final confirmedBooking = booking.copyWith(
      status: BookingStatus.confirmed,
      paymentId: demoPaymentId,
      exactLat: 19.0550,
      exactLng: 72.8300,
      exactAddress: '14, Linking Road, Bandra West, Mumbai - 400050',
      confirmedAt: DateTime.now(),
    );
    state = state.copyWith(
      currentBooking: confirmedBooking,
      flowStatus: BookingFlowStatus.confirmed,
    );
  }

  void resetFlow() {
    state = state.copyWith(
      flowStatus: BookingFlowStatus.idle,
    );
  }

  @override
  void dispose() {
    _razorpay?.clear();
    super.dispose();
  }
}