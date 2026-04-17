import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/charging_station.dart';
import '../providers/map_provider.dart';

class MapFilterBar extends ConsumerWidget {
  const MapFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(stationFiltersProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _FilterChip(
            label: 'All',
            isActive: filters.connectorType == null && filters.maxPrice == null,
            onTap: () => ref.read(stationFiltersProvider.notifier).state =
                const StationFilters(),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Type 2',
            icon: Icons.cable,
            isActive: filters.connectorType == ConnectorType.type2,
            onTap: () => ref.read(stationFiltersProvider.notifier).state =
                filters.copyWith(connectorType: ConnectorType.type2),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'CCS',
            icon: Icons.flash_on,
            isActive: filters.connectorType == ConnectorType.ccs,
            onTap: () => ref.read(stationFiltersProvider.notifier).state =
                filters.copyWith(connectorType: ConnectorType.ccs),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'CHAdeMO',
            isActive: filters.connectorType == ConnectorType.chademo,
            onTap: () => ref.read(stationFiltersProvider.notifier).state =
                filters.copyWith(connectorType: ConnectorType.chademo),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: '≤ ₹10/kWh',
            icon: Icons.currency_rupee,
            isActive: filters.maxPrice == 10,
            onTap: () => ref.read(stationFiltersProvider.notifier).state =
                filters.copyWith(maxPrice: 10),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Fast (>22kW)',
            icon: Icons.bolt,
            isActive: filters.minPower == 22,
            onTap: () => ref.read(stationFiltersProvider.notifier).state =
                filters.copyWith(minPower: 22),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.primaryGreen.withOpacity(0.15)
              : AppTheme.darkCard.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppTheme.primaryGreen : AppTheme.darkBorder,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isActive ? AppTheme.primaryGreen : AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppTheme.primaryGreen : AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
