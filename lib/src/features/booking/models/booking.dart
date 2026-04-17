import 'package:equatable/equatable.dart';
import '../../map_discovery/models/charging_station.dart';

enum BookingStatus {
  pending,      // Created, awaiting payment
  confirmed,    // Payment successful
  active,       // Charging in progress
  completed,    // Session done
  cancelled,    // Cancelled by rider or host
  expired,      // Payment not made in time
}

class Booking extends Equatable {
  final String id;
  final String riderId;
  final String hostId;
  final String stationId;
  final ChargingStation? station;
  final DateTime scheduledStart;
  final DateTime scheduledEnd;
  final double estimatedKwh;
  final double totalAmount;
  final BookingStatus status;
  final String? paymentId;
  final String? razorpayOrderId;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? completedAt;

  // Only available post-payment
  final double? exactLat;
  final double? exactLng;
  final String? exactAddress;

  const Booking({
    required this.id,
    required this.riderId,
    required this.hostId,
    required this.stationId,
    this.station,
    required this.scheduledStart,
    required this.scheduledEnd,
    required this.estimatedKwh,
    required this.totalAmount,
    required this.status,
    this.paymentId,
    this.razorpayOrderId,
    required this.createdAt,
    this.confirmedAt,
    this.completedAt,
    this.exactLat,
    this.exactLng,
    this.exactAddress,
  });

  bool get isConfirmed => status == BookingStatus.confirmed || status == BookingStatus.active;
  bool get hasExactLocation => exactLat != null && exactLng != null;
  bool get isPaid => paymentId != null && paymentId!.isNotEmpty;

  Duration get duration => scheduledEnd.difference(scheduledStart);

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: json['id'].toString(),
    riderId: json['rider_id'].toString(),
    hostId: json['host_id'].toString(),
    stationId: json['station_id'].toString(),
    station: json['station'] != null
        ? ChargingStation.fromJson(json['station'])
        : null,
    scheduledStart: DateTime.parse(json['scheduled_start']),
    scheduledEnd: DateTime.parse(json['scheduled_end']),
    estimatedKwh: (json['estimated_kwh'] ?? 0.0).toDouble(),
    totalAmount: (json['total_amount'] ?? 0.0).toDouble(),
    status: _parseStatus(json['status']),
    paymentId: json['payment_id'],
    razorpayOrderId: json['razorpay_order_id'],
    createdAt: DateTime.parse(json['created_at']),
    confirmedAt: json['confirmed_at'] != null ? DateTime.tryParse(json['confirmed_at']) : null,
    completedAt: json['completed_at'] != null ? DateTime.tryParse(json['completed_at']) : null,
    exactLat: json['exact_lat'] != null ? (json['exact_lat']).toDouble() : null,
    exactLng: json['exact_lng'] != null ? (json['exact_lng']).toDouble() : null,
    exactAddress: json['exact_address'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'rider_id': riderId,
    'host_id': hostId,
    'station_id': stationId,
    'scheduled_start': scheduledStart.toIso8601String(),
    'scheduled_end': scheduledEnd.toIso8601String(),
    'estimated_kwh': estimatedKwh,
    'total_amount': totalAmount,
    'status': status.name,
    'payment_id': paymentId,
    'created_at': createdAt.toIso8601String(),
  };

  Booking copyWith({
    BookingStatus? status,
    String? paymentId,
    double? exactLat,
    double? exactLng,
    String? exactAddress,
    DateTime? confirmedAt,
  }) =>
      Booking(
        id: id,
        riderId: riderId,
        hostId: hostId,
        stationId: stationId,
        station: station,
        scheduledStart: scheduledStart,
        scheduledEnd: scheduledEnd,
        estimatedKwh: estimatedKwh,
        totalAmount: totalAmount,
        status: status ?? this.status,
        paymentId: paymentId ?? this.paymentId,
        razorpayOrderId: razorpayOrderId,
        createdAt: createdAt,
        confirmedAt: confirmedAt ?? this.confirmedAt,
        completedAt: completedAt,
        exactLat: exactLat ?? this.exactLat,
        exactLng: exactLng ?? this.exactLng,
        exactAddress: exactAddress ?? this.exactAddress,
      );

  static BookingStatus _parseStatus(String? status) {
    switch (status) {
      case 'confirmed': return BookingStatus.confirmed;
      case 'active': return BookingStatus.active;
      case 'completed': return BookingStatus.completed;
      case 'cancelled': return BookingStatus.cancelled;
      case 'expired': return BookingStatus.expired;
      default: return BookingStatus.pending;
    }
  }

  @override
  List<Object?> get props => [id, status, paymentId];
}
