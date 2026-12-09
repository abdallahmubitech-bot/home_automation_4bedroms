import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../widgets/appearance_card.dart';
import '../widgets/building_manager_card.dart';
import '../widgets/hub_manager_card.dart';

/// Settings tab — appearance, ESP32 Hub Manager, building profile and
/// about info.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
                Text('Settings', style: text.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'Appearance, hubs and the building profile.',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate.fixed(<Widget>[
              AppearanceCard(),
              SizedBox(height: 14),
              HubManagerCard(),
              SizedBox(height: 14),
              BuildingManagerCard(),
              SizedBox(height: 14),
              _AboutCard(),
            ]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.lightbulb,
                    size: 19, color: AppColors.amber),
              ),
              const SizedBox(width: 10),
              Text('HomeCore', style: text.titleMedium),
              const Spacer(),
              Text('v1.0.0', style: text.labelSmall),
            ],
          ),
          const SizedBox(height: 12),
          Text('ESP32 HTTP API used by this app', style: text.labelSmall),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.darkBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'GET http://<hub>/relay?ch=<0-63>&state=<0|1>',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.cyan,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'GET http://<hub>/state  →  {"ch":[0,1,…]}',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.amber,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Firmware: firmware/HomeCoreRelayHub/HomeCoreRelayHub.ino — '
            '16-channel relay hub with physical wall-switch fallback. '
            'Feature-first clean architecture under lib/.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}
