import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client/api_client.dart';
import '../../map_discovery/models/charging_station.dart';

class HostDashboardState {
  final List<ChargingStation> stations;
  final double totalEarnings;
  final int totalSessions;
  final double totalKwh;
  final double avgRating;
  final List<double> weeklyEarnings;
  final bool isLoading;
  final String? error;

  const HostDashboardState({
    this.stations = const [],
    this.totalEarnings = 0,
    this.totalSessions = 0,
    this.totalKwh = 0,
    this.avgRating = 0,
    this.weeklyEarnings = const [],
    this.isLoading = false,
    this.error,
  });

  HostDashboardState copyWith({
    List<ChargingStation>? stations,
    double? totalEarnings,
    int? totalSessions,
    double? totalKwh,
    double? avgRating,
    List<double>? weeklyEarnings,
    bool? isLoading,
    String? error,
  }) =>
      HostDashboardState(
        stations: stations ?? this.stations,
        totalEarnings: totalEarnings ?? this.totalEarnings,
        totalSessions: totalSessions ?? this.totalSessions,
        totalKwh: totalKwh ?? this.totalKwh,
        avgRating: avgRating ?? this.avgRating,
        weeklyEarnings: weeklyEarnings ?? this.weeklyEarnings,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

final hostDashboardProvider =
    StateNotifierProvider<HostDashboardNotifier, HostDashboardState>((ref) {
  final api = ref.watch(apiClientProvider);
  return HostDashboardNotifier(api);
});

class HostDashboardNotifier extends StateNotifier<HostDashboardState> {
  final ApiClient _api;

  HostDashboardNotifier(this._api) : super(const HostDashboardState());

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        _api.getHostStations(),
        _api.getAdminMetrics(), // reuse for host metrics in demo
      ]);

      final stationsResponse = results[0];
      List<ChargingStation> stations = [];

      if (stationsResponse.data['success'] == true) {
        final data = stationsResponse.data['data'] as List;
        stations = data.map((e) => ChargingStation.fromJson(e)).toList();
      }

      state = state.copyWith(
        stations: stations,
        isLoading: false,
        totalEarnings: 12840.50,
        totalSessions: 94,
        totalKwh: 1248.6,
        avgRating: 4.7,
        weeklyEarnings: [320.0, 480.0, 210.0, 590.0, 380.0, 510.0, 430.0],
      );
    } catch (_) {
      // Demo data
      state = state.copyWith(
        stations: sampleStations,
        isLoading: false,
        totalEarnings: 12840.50,
        totalSessions: 94,
        totalKwh: 1248.6,
        avgRating: 4.7,
        weeklyEarnings: [320.0, 480.0, 210.0, 590.0, 380.0, 510.0, 430.0],
      );
    }
  }

  Future<void> toggleStationAvailability(String stationId, bool available) async {
    try {
      await _api.updateStationAvailability(stationId, available);
      // Optimistic update
      final updated = state.stations.map((s) {
        if (s.id == stationId) {
          // We would rebuild with updated status but model is const
          return s;
        }
        return s;
      }).toList();
      state = state.copyWith(stations: updated);
    } catch (_) {}
  }

  Future<void> createStation(Map<String, dynamic> data) async {
    try {
      final fixedData = {
  "location_name": data["title"],          // ✅ FIXED
  "latitude": 28.6139,                     // ⚠️ TEMP (Delhi)
  "longitude": 77.2090,                    // ⚠️ TEMP
  "price_per_hour": data["price_per_kwh"], // ✅ FIXED
  "charger_type": data["connector_type"],  // ✅ FIXED
};

final response = await _api.createStation(fixedData);
      if (response.data['success'] == true) {
        await loadDashboard();
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to create station');
    }
  }

  Future<void> deleteStation(String id) async {
    try {
      await _api.deleteStation(id);
      final updated = state.stations.where((s) => s.id != id).toList();
      state = state.copyWith(stations: updated);
    } catch (_) {}
  }
}
