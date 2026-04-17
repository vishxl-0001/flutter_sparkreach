import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/spark_button.dart';
import '../models/charging_station.dart';

class StationBottomSheet extends ConsumerWidget {
  final ChargingStation station;

  const StationBottomSheet({super.key, required this.station});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppTheme.darkBorder),
              left: BorderSide(color: AppTheme.darkBorder),
              right: BorderSide(color: AppTheme.darkBorder),
            ),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: AppTheme.darkBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Status + Title
                  Row(
                    children: [
                      _StatusBadge(status: station.status),
                      const Spacer(),
                      _RatingBadge(rating: station.rating, reviews: station.totalReviews),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Text(
                    station.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),

                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '📍 Approximate area • Exact location revealed after booking',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Specs grid
                  Row(
                    children: [
                      _SpecCard(
                        icon: Icons.bolt,
                        value: '${station.powerKw} kW',
                        label: 'Power',
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 12),
                      _SpecCard(
                        icon: Icons.cable,
                        value: station.connectorLabel,
                        label: 'Connector',
                        color: AppTheme.electricBlue,
                      ),
                      const SizedBox(width: 12),
                      _SpecCard(
                        icon: Icons.currency_rupee,
                        value: '₹${station.pricePerKwh}',
                        label: 'Per kWh',
                        color: AppTheme.primaryTeal,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Host info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.darkSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.darkBorder),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppTheme.primaryTeal.withOpacity(0.2),
                          child: Text(
                            station.hostName.isNotEmpty ? station.hostName[0] : '?',
                            style: const TextStyle(color: AppTheme.primaryTeal, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              station.hostName,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              'Verified Host',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        const Icon(Icons.verified, color: AppTheme.primaryGreen, size: 18),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Amenities
                  if (station.amenities.isNotEmpty) ...[
                    Text(
                      'Amenities',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: station.amenities
                          .map((a) => _AmenityChip(label: a))
                          .toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Privacy notice
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.electricBlue.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.electricBlue.withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_outline,
                            size: 18, color: AppTheme.electricBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Exact address revealed only after booking confirmation & payment.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.electricBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Book button
                  SparkButton(
                    label: station.isAvailable ? 'Book This Charger' : 'Not Available',
                    onPressed: station.isAvailable
                        ? () {
                            Navigator.of(context).pop();
                            context.push('/app/booking/new?stationId=${station.id}');
                          }
                        : null,
                    gradient: station.isAvailable
                        ? SparkGradients.primaryGradient
                        : null,
                    icon: Icons.bolt,
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final StationStatus status;
  const _StatusBadge({required this.status});

  Color get _color {
    switch (status) {
      case StationStatus.available: return AppTheme.primaryGreen;
      case StationStatus.occupied: return AppTheme.warningAmber;
      case StationStatus.offline: return AppTheme.errorRed;
      case StationStatus.maintenance: return AppTheme.textSecondary;
    }
  }

  String get _label {
    switch (status) {
      case StationStatus.available: return 'Available';
      case StationStatus.occupied: return 'Occupied';
      case StationStatus.offline: return 'Offline';
      case StationStatus.maintenance: return 'Maintenance';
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: _color),
          ),
          const SizedBox(width: 6),
          Text(_label, style: TextStyle(color: _color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  final double rating;
  final int reviews;
  const _RatingBadge({required this.rating, required this.reviews});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_rounded, color: AppTheme.warningAmber, size: 18),
        const SizedBox(width: 4),
        Text(
          rating.toStringAsFixed(1),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          ' ($reviews)',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _SpecCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _SpecCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmenityChip extends StatelessWidget {
  final String label;
  const _AmenityChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }
}
