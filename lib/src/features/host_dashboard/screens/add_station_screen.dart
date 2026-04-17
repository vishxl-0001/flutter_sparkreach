import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/spark_button.dart';
import '../../../shared/widgets/spark_text_field.dart';
import '../../map_discovery/models/charging_station.dart';
import '../providers/host_provider.dart';

class AddStationScreen extends ConsumerStatefulWidget {
  const AddStationScreen({super.key});

  @override
  ConsumerState<AddStationScreen> createState() => _AddStationScreenState();
}

class _AddStationScreenState extends ConsumerState<AddStationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _addressController = TextEditingController();
  final _priceController = TextEditingController();
  final _powerController = TextEditingController();

  ConnectorType _selectedConnector = ConnectorType.type2;
  bool _isSaving = false;

  final Map<String, bool> _availability = {
    'mon': true, 'tue': true, 'wed': true,
    'thu': true, 'fri': true, 'sat': false, 'sun': false,
  };

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _powerController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    await ref.read(hostDashboardProvider.notifier).createStation({
      'title': _titleController.text.trim(),
      'description': _descController.text.trim(),
      'address': _addressController.text.trim(),
      'price_per_kwh': double.tryParse(_priceController.text) ?? 0,
      'power_kw': double.tryParse(_powerController.text) ?? 0,
      'connector_type': _selectedConnector.name,
      'availability': _availability,
    });

    setState(() => _isSaving = false);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkSlate,
      appBar: AppBar(
        backgroundColor: AppTheme.darkSurface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'List Your Charger',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.textPrimary),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeader(title: 'Basic Info'),
              const SizedBox(height: 12),
              SparkTextField(
                controller: _titleController,
                label: 'Station Name',
                hint: 'e.g. Home Charger - Bandra West',
                prefixIcon: Icons.ev_station_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              SparkTextField(
                controller: _descController,
                label: 'Description',
                hint: 'Tell riders about your charger location & access',
                prefixIcon: Icons.description_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              SparkTextField(
                controller: _addressController,
                label: 'Address',
                hint: 'Full address (exact location kept private)',
                prefixIcon: Icons.location_on_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),

              const SizedBox(height: 24),
              const _SectionHeader(title: 'Charger Specs'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: SparkTextField(
                      controller: _priceController,
                      label: 'Price (₹/kWh)',
                      hint: '8.50',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.currency_rupee,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SparkTextField(
                      controller: _powerController,
                      label: 'Power (kW)',
                      hint: '7.4',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.bolt_outlined,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Text(
                'Connector Type',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              _ConnectorSelector(
                selected: _selectedConnector,
                onChanged: (c) => setState(() => _selectedConnector = c),
              ),

              const SizedBox(height: 24),
              const _SectionHeader(title: 'Availability'),
              const SizedBox(height: 12),
              _AvailabilityPicker(
                availability: _availability,
                onChanged: (day, val) => setState(() => _availability[day] = val),
              ),

              const SizedBox(height: 32),

              SparkButton(
                label: 'List My Charger',
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _save,
                gradient: SparkGradients.hostGradient,
                icon: Icons.check_circle_outline,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 20, color: AppTheme.primaryTeal,
          margin: const EdgeInsets.only(right: 10)),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ConnectorSelector extends StatelessWidget {
  final ConnectorType selected;
  final ValueChanged<ConnectorType> onChanged;

  const _ConnectorSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: ConnectorType.values.map((c) {
        final isSelected = c == selected;
        return GestureDetector(
          onTap: () => onChanged(c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primaryTeal.withOpacity(0.15) : AppTheme.darkCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? AppTheme.primaryTeal : AppTheme.darkBorder,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Text(
              c.name.toUpperCase(),
              style: TextStyle(
                color: isSelected ? AppTheme.primaryTeal : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AvailabilityPicker extends StatelessWidget {
  final Map<String, bool> availability;
  final void Function(String day, bool val) onChanged;

  const _AvailabilityPicker({required this.availability, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Row(
      children: List.generate(7, (i) {
        final day = days[i];
        final isOn = availability[day] ?? false;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(day, !isOn),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isOn ? AppTheme.primaryTeal.withOpacity(0.15) : AppTheme.darkCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isOn ? AppTheme.primaryTeal : AppTheme.darkBorder,
                ),
              ),
              child: Text(
                labels[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isOn ? AppTheme.primaryTeal : AppTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
