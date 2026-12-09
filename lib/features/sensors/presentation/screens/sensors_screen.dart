import 'package:flutter/material.dart';

import '../../../../core/widgets/section_header.dart';
import '../../../cameras/presentation/widgets/cameras_section.dart';
import '../widgets/sensors_section.dart';

/// **Security & Sensors** tab — a clean modular placeholder that already
/// composes the `features/cameras` and `features/sensors` modules, so
/// future ESP32-CAM / temperature / voltage integrations drop straight
/// into these slots.
class SecuritySensorsScreen extends StatelessWidget {
  const SecuritySensorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Security & Sensors', style: text.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'Cameras and environmental monitoring — module slots '
                  'ready for hardware.',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: SectionHeader(
              title: 'Cameras',
              subtitle: 'ESP32-CAM streams & snapshots',
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: CamerasSection(),
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 28, 16, 4),
            child: SectionHeader(
              title: 'Environment',
              subtitle: 'Temperature, humidity, voltage & current',
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SensorsSection(),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}
