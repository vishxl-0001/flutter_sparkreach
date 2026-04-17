import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/spark_button.dart';
import '../providers/booking_provider.dart';

class BookingNewScreen extends ConsumerStatefulWidget {
  final String stationId;

  const BookingNewScreen({super.key, required this.stationId});

  @override
  ConsumerState<BookingNewScreen> createState() => _BookingNewScreenState();
}

class _BookingNewScreenState extends ConsumerState<BookingNewScreen> {
  DateTime selectedDate = DateTime.now();
  TimeOfDay startTime = TimeOfDay.now();
  int durationMinutes = 60;
  double energy = 10;

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("New Booking")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Date
            ListTile(
              title: const Text("Date"),
              subtitle: Text(selectedDate.toString().split(' ')[0]),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 30)),
                );
                if (picked != null) {
                  setState(() => selectedDate = picked);
                }
              },
            ),

            // Time
            ListTile(
              title: const Text("Start Time"),
              subtitle: Text(startTime.format(context)),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: startTime,
                );
                if (picked != null) {
                  setState(() => startTime = picked);
                }
              },
            ),

            const SizedBox(height: 10),

            // Duration
            Slider(
              value: durationMinutes.toDouble(),
              min: 30,
              max: 240,
              divisions: 7,
              label: "$durationMinutes min",
              onChanged: (v) => setState(() => durationMinutes = v.toInt()),
            ),

            // Energy
            Slider(
              value: energy,
              min: 5,
              max: 50,
              divisions: 9,
              label: "$energy kWh",
              onChanged: (v) => setState(() => energy = v),
            ),

            const Spacer(),

            SparkButton(
              label: "Create Booking",
              isLoading: bookingState.isLoading,
              onPressed: () async {
                final start = DateTime(
                  selectedDate.year,
                  selectedDate.month,
                  selectedDate.day,
                  startTime.hour,
                  startTime.minute,
                );

                final end = start.add(Duration(minutes: durationMinutes));
                final totalAmount = energy * 10; // simple pricing

                final booking = await ref
                    .read(bookingNotifierProvider.notifier)
                    .createBooking(
                      stationId: widget.stationId,
                      hostId: "1", // ✅ TEMP
                      scheduledStart: start,
                      scheduledEnd: end,
                      estimatedKwh: energy,
                      totalAmount: totalAmount,
                    );

                // 1. MUST check if the widget is still mounted after an async call
                if (!context.mounted) return;

                if (booking != null) {
                  // 2. Use GoRouter for consistency and to prevent routing crashes
                  Navigator.pushReplacementNamed(context,'/app/booking/${booking.id}');
                } else {
                  // 3. Catch silent failures and alert the user
                  final errorMsg = ref.read(bookingNotifierProvider).error ?? 'Failed to create booking';
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(errorMsg),
                      backgroundColor: AppTheme.errorRed, // Make sure errorRed exists in AppTheme
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
