import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

enum ConnectorType { type1, type2, ccs, chademo, gbt }

enum StationStatus { available, occupied, offline, maintenance }

class ChargingStation extends Equatable {
  final String id;
  final String hostId;
  final String hostName;
  final String title;
  final String description;
  final String address;

  // Privacy-aware location: always provided as approximate
  final double approxLat;
  final double approxLng;

  // Exact location - only revealed post-payment
  final double? exactLat;
  final double? exactLng;

  final double pricePerKwh;
  final double powerKw;
  final ConnectorType connectorType;
  final StationStatus status;
  final double rating;
  final int totalReviews;
  final List<String> amenities;
  final List<String> imageUrls;
  final Map<String, bool> availability; // day -> is available
  final DateTime? lastSeen;

  const ChargingStation({
    required this.id,
    required this.hostId,
    required this.hostName,
    required this.title,
    required this.description,
    required this.address,
    required this.approxLat,
    required this.approxLng,
    this.exactLat,
    this.exactLng,
    required this.pricePerKwh,
    required this.powerKw,
    required this.connectorType,
    required this.status,
    required this.rating,
    required this.totalReviews,
    required this.amenities,
    required this.imageUrls,
    required this.availability,
    this.lastSeen,
  });

  LatLng get approxLocation => LatLng(approxLat, approxLng);
  LatLng? get exactLocation => exactLat != null && exactLng != null
      ? LatLng(exactLat!, exactLng!)
      : null;

  bool get isAvailable => status == StationStatus.available;

  String get connectorLabel {
    switch (connectorType) {
      case ConnectorType.type1:
        return 'Type 1';
      case ConnectorType.type2:
        return 'Type 2';
      case ConnectorType.ccs:
        return 'CCS';
      case ConnectorType.chademo:
        return 'CHAdeMO';
      case ConnectorType.gbt:
        return 'GB/T';
    }
  }

  factory ChargingStation.fromJson(Map<String, dynamic> json) =>
      ChargingStation(
        id: json['id'].toString(),
        hostId: json['host_id'].toString(),
        hostName: json['host_name'] ?? 'Unknown Host',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        address: json['address'] ?? '',
        approxLat: double.tryParse(json['approx_lat']?.toString() ?? '') ??
            double.tryParse(json['latitude']?.toString() ?? '') ??
            0.0,
        approxLng: double.tryParse(json['approx_lng']?.toString() ?? '') ??
            double.tryParse(json['longitude']?.toString() ?? '') ??
            0.0,
        exactLat:
            json['exact_lat'] != null ? (json['exact_lat']).toDouble() : null,
        exactLng:
            json['exact_lng'] != null ? (json['exact_lng']).toDouble() : null,
        pricePerKwh:
            double.tryParse(json['price_per_kwh']?.toString() ?? '') ?? 0.0,
        powerKw: double.tryParse(json['power_kw']?.toString() ?? '') ?? 60,
        connectorType: _parseConnector(json['connector_type']),
        status: _parseStatus(json['status']),
        rating: (json['rating'] ?? 0.0).toDouble(),
        totalReviews: json['total_reviews'] ?? 0,
        amenities: List<String>.from(json['amenities'] ?? []),
        imageUrls: List<String>.from(json['image_urls'] ?? []),
        availability: Map<String, bool>.from(json['availability'] ?? {}),
        lastSeen: json['last_seen'] != null
            ? DateTime.tryParse(json['last_seen'])
            : null,
      );

  static ConnectorType _parseConnector(String? type) {
    switch (type) {
      case 'type2':
        return ConnectorType.type2;
      case 'ccs':
        return ConnectorType.ccs;
      case 'chademo':
        return ConnectorType.chademo;
      case 'gbt':
        return ConnectorType.gbt;
      default:
        return ConnectorType.type1;
    }
  }

  static StationStatus _parseStatus(String? status) {
    switch (status) {
      case 'occupied':
        return StationStatus.occupied;
      case 'offline':
        return StationStatus.offline;
      case 'maintenance':
        return StationStatus.maintenance;
      default:
        return StationStatus.available;
    }
  }

  @override
  List<Object?> get props => [id, status, approxLat, approxLng];
}

// Sample data for development/demo
List<ChargingStation> get sampleStations => [
      const ChargingStation(
        id: '1',
        hostId: 'h1',
        hostName: 'Priya Sharma',
        title: 'Home Charger - Bandra',
        description:
            'Type 2 AC charger available in my covered parking. Quiet residential area.',
        address: 'Bandra West, Mumbai',
        approxLat: 19.0596,
        approxLng: 72.8295,
        pricePerKwh: 8.50,
        powerKw: 7.4,
        connectorType: ConnectorType.type2,
        status: StationStatus.available,
        rating: 4.8,
        totalReviews: 47,
        amenities: ['Covered Parking', 'WiFi', 'Restroom', 'CCTV'],
        imageUrls: [],
        availability: {
          'mon': true,
          'tue': true,
          'wed': true,
          'thu': true,
          'fri': false,
          'sat': true,
          'sun': true
        },
      ),
      const ChargingStation(
        id: '2',
        hostId: 'h2',
        hostName: 'Rahul Mehta',
        title: 'Fast CCS Charger',
        description:
            'DC fast charger in basement parking. Great for quick top-ups.',
        address: 'Koramangala, Bangalore',
        approxLat: 12.9352,
        approxLng: 77.6245,
        pricePerKwh: 12.00,
        powerKw: 50,
        connectorType: ConnectorType.ccs,
        status: StationStatus.available,
        rating: 4.6,
        totalReviews: 92,
        amenities: ['24/7 Access', 'CCTV', 'AC Lounge'],
        imageUrls: [],
        availability: {
          'mon': true,
          'tue': true,
          'wed': true,
          'thu': true,
          'fri': true,
          'sat': true,
          'sun': true
        },
      ),
      const ChargingStation(
        id: '3',
        hostId: 'h3',
        hostName: 'Ananya Krishnan',
        title: 'Green Energy Charger',
        description: 'Solar-powered Type 2 charger. Eco-friendly charging!',
        address: 'Jubilee Hills, Hyderabad',
        approxLat: 17.4326,
        approxLng: 78.4071,
        pricePerKwh: 7.00,
        powerKw: 11,
        connectorType: ConnectorType.type2,
        status: StationStatus.available,
        rating: 4.9,
        totalReviews: 31,
        amenities: ['Solar Powered', 'Garden View', 'Parking'],
        imageUrls: [],
        availability: {
          'mon': true,
          'tue': true,
          'wed': true,
          'thu': true,
          'fri': true,
          'sat': false,
          'sun': false
        },
      ),
    ];
