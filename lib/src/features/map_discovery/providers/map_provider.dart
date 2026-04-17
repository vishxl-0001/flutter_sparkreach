import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api_client/api_client.dart';
import '../models/charging_station.dart';

// ─── Location Provider ────────────────────────────────────────────────────────

final locationProvider = FutureProvider<LatLng?>((ref) async {
  final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) return null;

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return null;
  }
  if (permission == LocationPermission.deniedForever) return null;

  try {
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 10),
    );
    return LatLng(position.latitude, position.longitude);
  } catch (_) {
    // Fallback to last known
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) return LatLng(last.latitude, last.longitude);
    return null;
  }
});

// ─── Station Filters ──────────────────────────────────────────────────────────

class StationFilters {
  final ConnectorType? connectorType;
  final double? maxPrice;
  final double? minPower;
  final StationStatus? status;
  final double searchRadius;

  const StationFilters({
    this.connectorType,
    this.maxPrice,
    this.minPower,
    this.status,
    this.searchRadius = 10.0,
  });

  StationFilters copyWith({
    ConnectorType? connectorType,
    double? maxPrice,
    double? minPower,
    StationStatus? status,
    double? searchRadius,
    bool clearConnector = false,
    bool clearMaxPrice = false,
  }) =>
      StationFilters(
        connectorType: clearConnector ? null : connectorType ?? this.connectorType,
        maxPrice: clearMaxPrice ? null : maxPrice ?? this.maxPrice,
        minPower: minPower ?? this.minPower,
        status: status ?? this.status,
        searchRadius: searchRadius ?? this.searchRadius,
      );
}

final stationFiltersProvider =
    StateProvider<StationFilters>((ref) => const StationFilters());

// ─── Connector Mapper ─────────────────────────────────────────────────────────

String? mapConnector(ConnectorType? type) {
  switch (type) {
    case ConnectorType.type2:
      return 'Type 2';
    case ConnectorType.ccs:
      return 'CCS';
    case ConnectorType.chademo:
      return 'CHAdeMO';
    default:
      return null;
  }
}

// ─── Stations Provider ────────────────────────────────────────────────────────

final stationsProvider = FutureProvider.autoDispose<List<ChargingStation>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final location = ref.watch(locationProvider).valueOrNull;
  final filters = ref.watch(stationFiltersProvider);

  try {
    final response = await api.getStations(
      lat: location?.latitude,
      lng: location?.longitude,
      radius: filters.searchRadius,
      // Fixed: Using mapper instead of .name to match backend expectations
      connectorType: mapConnector(filters.connectorType),
      maxPrice: filters.maxPrice,
    );

    if (response.data['success'] == true) {
      final List<dynamic> data = response.data['data'];
      return data.map((e) => ChargingStation.fromJson(e)).toList();
    }
    return [];
  } catch (_) {
    // Return sample data when API is unavailable (dev mode)
    return sampleStations;
  }
});

// Filtered chargers selector
final filteredStationsProvider = Provider<AsyncValue<List<ChargingStation>>>((ref) {
  final stationsAsync = ref.watch(stationsProvider);
  final filters = ref.watch(stationFiltersProvider);

  return stationsAsync.whenData((stations) {
    return stations.where((s) {
      if (filters.connectorType != null && s.connectorType != filters.connectorType) {
        return false;
      }
      if (filters.maxPrice != null && s.pricePerKwh > filters.maxPrice!) {
        return false;
      }
      if (filters.minPower != null && s.powerKw < filters.minPower!) {
        return false;
      }
      if (filters.status != null && s.status != filters.status) {
        return false;
      }
      return true;
    }).toList();
  });
});

// ─── Selected Station ─────────────────────────────────────────────────────────

final selectedStationProvider = StateProvider<ChargingStation?>((ref) => null);

// ─── Map Camera State ─────────────────────────────────────────────────────────

class MapCameraState {
  final LatLng center;
  final double zoom;

  const MapCameraState({
    required this.center,
    required this.zoom,
  });

  static const defaultCenter = LatLng(20.5937, 78.9629); // India center
  static const defaultZoom = 5.0;

  MapCameraState copyWith({LatLng? center, double? zoom}) => MapCameraState(
    center: center ?? this.center,
    zoom: zoom ?? this.zoom,
  );
}

final mapCameraProvider = StateNotifierProvider<MapCameraNotifier, MapCameraState>((ref) {
  return MapCameraNotifier();
});

class MapCameraNotifier extends StateNotifier<MapCameraState> {
  MapCameraNotifier()
      : super(const MapCameraState(
          center: MapCameraState.defaultCenter,
          zoom: MapCameraState.defaultZoom,
        ));

  void moveTo(LatLng location, {double zoom = 14.0}) {
    state = state.copyWith(center: location, zoom: zoom);
  }

  void zoomIn() => state = state.copyWith(zoom: (state.zoom + 1).clamp(1, 19));
  void zoomOut() => state = state.copyWith(zoom: (state.zoom - 1).clamp(1, 19));

  void fitToUserLocation(LatLng userLocation) {
    state = state.copyWith(center: userLocation, zoom: 13.0);
  }
}