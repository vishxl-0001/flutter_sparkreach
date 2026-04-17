import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/charging_station.dart';
import '../providers/map_provider.dart';
import '../widgets/station_bottom_sheet.dart';
import '../widgets/station_marker.dart';
import '../widgets/map_filter_bar.dart';

class MapDiscoveryScreen extends ConsumerStatefulWidget {
  const MapDiscoveryScreen({super.key});

  @override
  ConsumerState<MapDiscoveryScreen> createState() => _MapDiscoveryScreenState();
}

class _MapDiscoveryScreenState extends ConsumerState<MapDiscoveryScreen> {
  late final MapController _mapController;
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  // Sheet snap sizes: collapsed (cards peek) → half → full
  static const double _minSnap = 0.13;
  static const double _midSnap = 0.45;
  static const double _maxSnap = 0.88;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerOnUser());
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _centerOnUser() async {
    final locAsync = ref.read(locationProvider);

    locAsync.whenData((location) {
      if (location != null) {
        _mapController.move(location, 14.0);
      }
    });
  }

  void _onStationTap(ChargingStation station) {
    ref.read(selectedStationProvider.notifier).state = station;
    _mapController.move(station.approxLocation, 15.0);
    // Snap sheet to mid to show the detail
    _sheetController.animateTo(
      _midSnap,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StationBottomSheet(station: station),
    );
  }

  void _onStationCardTap(ChargingStation station) {
    _mapController.move(station.approxLocation, 15.5);
    ref.read(selectedStationProvider.notifier).state = station;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StationBottomSheet(station: station),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stationsAsync = ref.watch(filteredStationsProvider);
    final userLocationAsync = ref.watch(locationProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkSlate,
      body: Stack(
        children: [
          // ── Full-screen Map ────────────────────────────────────────────────
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: const LatLng(20.5937, 78.9629),
                initialZoom: 5.0,
                maxZoom: 18.0,
                minZoom: 3.0,
                onTap: (_, __) {
                  ref.read(selectedStationProvider.notifier).state = null;
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sparkreach.app',
                  tileBuilder: _darkModeTileBuilder,
                ),
                stationsAsync.when(
                  data: (stations) => MarkerLayer(
                    markers:
                        stations.map((s) => _buildStationMarker(s)).toList(),
                  ),
                  loading: () => const MarkerLayer(markers: []),
                  error: (_, __) => const MarkerLayer(markers: []),
                ),
                userLocationAsync.when(
                  data: (loc) => loc != null
                      ? MarkerLayer(markers: [_buildUserMarker(loc)])
                      : const MarkerLayer(markers: []),
                  loading: () => const MarkerLayer(markers: []),
                  error: (_, __) => const MarkerLayer(markers: []),
                ),
              ],
            ),
          ),

          // ── Top Bar ────────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TopBar(userName: user?.name.split(' ').first ?? 'Rider'),
                  const SizedBox(height: 10),
                  const MapFilterBar(),
                ],
              ),
            ),
          ),

          // ── FAB Controls ───────────────────────────────────────────────────
          Positioned(
            right: 16,
            bottom: 220,
            child: Column(
              children: [
                _MapFab(
                  icon: Icons.my_location,
                  onTap: _centerOnUser,
                ),
                const SizedBox(height: 8),
                _MapFab(
                  icon: Icons.add,
                  onTap: () => _mapController.move(
                    _mapController.camera.center,
                    (_mapController.camera.zoom + 1).clamp(1, 18),
                  ),
                ),
                const SizedBox(height: 8),
                _MapFab(
                  icon: Icons.remove,
                  onTap: () => _mapController.move(
                    _mapController.camera.center,
                    (_mapController.camera.zoom - 1).clamp(1, 18),
                  ),
                ),
              ],
            ),
          ),

          // ── Loading chip ────────────────────────────────────────────────────
          if (stationsAsync.isLoading)
            Positioned(
              top: 140,
              left: 0,
              right: 0,
              child: Center(child: _LoadingChip()),
            ),

          // ── Draggable Bottom Sheet ─────────────────────────────────────────
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: _minSnap,
            minChildSize: _minSnap,
            maxChildSize: _maxSnap,
            snap: true,
            snapSizes: const [_minSnap, _midSnap, _maxSnap],
            builder: (context, scrollController) {
              return _StationsSheet(
                scrollController: scrollController,
                stationsAsync: stationsAsync,
                onStationTap: _onStationCardTap,
              );
            },
          ),
        ],
      ),
    );
  }

  Marker _buildStationMarker(ChargingStation station) {
    return Marker(
      point: station.approxLocation,
      width: 60,
      height: 60,
      child: GestureDetector(
        onTap: () => _onStationTap(station),
        child: StationMarker(station: station),
      ),
    );
  }

  Marker _buildUserMarker(LatLng location) {
    return Marker(
      point: location,
      width: 50,
      height: 50,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.electricBlue.withOpacity(0.2),
          border: Border.all(color: AppTheme.electricBlue, width: 2),
        ),
        child: Center(
          child: Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.electricBlue,
            ),
          ),
        ),
      ),
    );
  }

  Widget _darkModeTileBuilder(
      BuildContext context, Widget tileWidget, TileImage tile) {
    return ColorFiltered(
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
      child: tileWidget,
    );
  }
}

// ─── Top Bar ──────────────────────────────────────────────────────────────────

class _TopBar extends ConsumerWidget {
  final String userName;
  const _TopBar({required this.userName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        // Search bar
        Expanded(
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.darkCard.withOpacity(0.96),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.darkBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 14),
                ShaderMask(
                  shaderCallback: (b) =>
                      SparkGradients.primaryGradient.createShader(b),
                  child: const Icon(Icons.bolt, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: TextField(
                    style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Find a charger near you...',
                      hintStyle: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 14),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.all(6),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: SparkGradients.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.tune,
                      color: AppTheme.darkSlate, size: 18),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Avatar/notification button
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppTheme.darkCard.withOpacity(0.96),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.darkBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : 'R',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryGreen,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Stations Bottom Sheet ────────────────────────────────────────────────────

class _StationsSheet extends StatelessWidget {
  final ScrollController scrollController;
  final AsyncValue<List<ChargingStation>> stationsAsync;
  final void Function(ChargingStation) onStationTap;

  const _StationsSheet({
    required this.scrollController,
    required this.stationsAsync,
    required this.onStationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppTheme.darkBorder, width: 0.5),
        ),
      ),
      child: CustomScrollView(
        controller: scrollController,
        slivers: [
          // Handle
          SliverToBoxAdapter(
            child: Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 16),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.darkBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),

          // Header row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  const Text(
                    'Nearby Chargers',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  stationsAsync.when(
                    data: (s) => _CountBadge(count: s.length),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'See all',
                      style: TextStyle(
                          color: AppTheme.primaryGreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Station list
          stationsAsync.when(
            data: (stations) {
              if (stations.isEmpty) {
                return SliverToBoxAdapter(child: _EmptyStations());
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _StationCard(
                    station: stations[i],
                    onTap: () => onStationTap(stations[i]),
                  ),
                  childCount: stations.length,
                ),
              );
            },
            loading: () => SliverToBoxAdapter(child: _SheetLoading()),
            error: (e, _) => SliverToBoxAdapter(child: _SheetError()),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }
}

// ─── Station Card ─────────────────────────────────────────────────────────────

class _StationCard extends StatelessWidget {
  final ChargingStation station;
  final VoidCallback onTap;

  const _StationCard({required this.station, required this.onTap});

  Color _typeColor(ConnectorType type) {
    switch (type) {
      case ConnectorType.ccs:
        return AppTheme.electricBlue;
      case ConnectorType.chademo:
        return AppTheme.warningAmber;
      case ConnectorType.gbt:
        return AppTheme.primaryTeal;
      default:
        return AppTheme.primaryGreen;
    }
  }

  Color _statusColor(StationStatus status) {
    switch (status) {
      case StationStatus.available:
        return AppTheme.primaryGreen;
      case StationStatus.occupied:
        return AppTheme.warningAmber;
      case StationStatus.maintenance:
        return AppTheme.electricBlue;
      case StationStatus.offline:
        return Colors.red;
    }
  }

  String _statusLabel(StationStatus status) {
    switch (status) {
      case StationStatus.available:
        return 'Available';
      case StationStatus.occupied:
        return 'Occupied';
      case StationStatus.maintenance:
        return 'Maintenance';
      case StationStatus.offline:
        return 'Offline';
    }
  }

  @override
  Widget build(BuildContext context) {
    final typeColor = _typeColor(station.connectorType);
    final statusColor = _statusColor(station.status);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.darkSlate,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.darkBorder, width: 0.5),
        ),
        child: Row(
          children: [
            // ── Icon ───────────────────────────────────────────────────────
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: typeColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: typeColor.withOpacity(0.3)),
              ),
              child: Icon(Icons.ev_station, color: typeColor, size: 26),
            ),
            const SizedBox(width: 14),

            // ── Info ───────────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    station.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),

                  // Connector badge + power
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          station.connectorLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: typeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${station.powerKw} kW',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Rating
                      if (station.totalReviews > 0) ...[
                        const Icon(Icons.star_rounded,
                            size: 11, color: AppTheme.warningAmber),
                        const SizedBox(width: 2),
                        Text(
                          station.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),

                  // Address
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: AppTheme.textSecondary),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          station.address,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // ── Price + Status ─────────────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${station.pricePerKwh.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const Text(
                  '/kWh',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                // Status dot + label
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _statusLabel(station.status),
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Count Badge ──────────────────────────────────────────────────────────────

class _CountBadge extends StatelessWidget {
  final int count;
  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryGreen,
        ),
      ),
    );
  }
}

// ─── Sheet States ─────────────────────────────────────────────────────────────

class _EmptyStations extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(32),
            ),
            child: const Icon(Icons.ev_station_outlined,
                color: AppTheme.primaryGreen, size: 30),
          ),
          const SizedBox(height: 14),
          const Text(
            'No chargers nearby',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try zooming out or searching a different area',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SheetLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation(AppTheme.primaryGreen),
        ),
      ),
    );
  }
}

class _SheetError extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          'Could not load stations',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}

// ─── Loading Chip (top) ───────────────────────────────────────────────────────

class _LoadingChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.darkCard.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation(AppTheme.primaryGreen),
            ),
          ),
          SizedBox(width: 8),
          Text(
            'Loading stations...',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ─── Map FAB ──────────────────────────────────────────────────────────────────

class _MapFab extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapFab({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: AppTheme.darkCard.withOpacity(0.96),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.darkBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: AppTheme.textPrimary, size: 20),
      ),
    );
  }
}
