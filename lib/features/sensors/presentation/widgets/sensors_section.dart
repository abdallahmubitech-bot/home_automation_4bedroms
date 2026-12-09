import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/sensor_reading.dart';
import '../providers/sensors_provider.dart';

/// Sensors section of the Security & Sensors tab.
class SensorsSection extends ConsumerWidget {
  const SensorsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<SensorReading>> readings =
        ref.watch(sensorReadingsProvider);

    return readings.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (Object error, StackTrace stackTrace) => EmptyState(
        icon: Icons.thermostat_outlined,
        accent: AppColors.danger,
        title: 'Sensor module error',
        message: '$error',
      ),
      data: (List<SensorReading> items) => items.isEmpty
          ? const EmptyState(
              icon: Icons.thermostat,
              accent: AppColors.amber,
              title: 'No sensor readings yet',
              message:
                  'The features/sensors module is scaffolded for temperature, '
                  'humidity, voltage and current nodes. Readings will stream '
                  'here once an ESP32 sensor node is paired.',
            )
          : _ReadingGrid(readings: items),
    );
  }
}

class _ReadingGrid extends StatelessWidget {
  const _ReadingGrid({required this.readings});

  final List<SensorReading> readings;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.1,
      ),
      children: <Widget>[
        for (final SensorReading reading in readings)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  reading.kind.label,
                  style: text.labelSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  reading.displayValue,
                  style: text.titleLarge?.copyWith(color: AppColors.cyan),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
