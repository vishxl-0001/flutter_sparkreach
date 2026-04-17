import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../models/charging_station.dart';

class StationMarker extends StatelessWidget {
  final ChargingStation station;

  const StationMarker({super.key, required this.station});

  Color get _markerColor {
    switch (station.status) {
      case StationStatus.available: return AppTheme.primaryGreen;
      case StationStatus.occupied: return AppTheme.warningAmber;
      case StationStatus.offline: return AppTheme.errorRed;
      case StationStatus.maintenance: return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Pin body
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _markerColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: _markerColor.withOpacity(0.5),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.ev_station,
            color: AppTheme.darkSlate,
            size: 22,
          ),
        ),
        // Pin tip
        CustomPaint(
          size: const Size(10, 6),
          painter: _PinTipPainter(color: _markerColor),
        ),
      ],
    );
  }
}

class _PinTipPainter extends CustomPainter {
  final Color color;
  _PinTipPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// Compact price badge for clustered view
class StationPriceBadge extends StatelessWidget {
  final ChargingStation station;
  const StationPriceBadge({super.key, required this.station});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withOpacity(0.4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Text(
        '₹${station.pricePerKwh}/kWh',
        style: const TextStyle(
          color: AppTheme.darkSlate,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
