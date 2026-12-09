import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/camera.dart';
import '../providers/cameras_provider.dart';

/// Cameras section of the Security & Sensors tab.
///
/// Renders configured ESP32-CAM streams, or a ready-state placeholder
/// while the module is still a scaffold.
class CamerasSection extends ConsumerWidget {
  const CamerasSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Camera>> cameras = ref.watch(camerasProvider);

    return cameras.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (Object error, StackTrace stack) => EmptyState(
        icon: Icons.videocam_off_outlined,
        accent: AppColors.danger,
        title: 'Camera module error',
        message: '$error',
      ),
      data: (List<Camera> items) => items.isEmpty
          ? const EmptyState(
              icon: Icons.videocam_outlined,
              accent: AppColors.cyan,
              title: 'No cameras paired yet',
              message:
                  'The features/cameras module is scaffolded and ready for '
                  'ESP32-CAM streams (MJPEG over http://<cam-ip>:81/stream). '
                  'Paired cameras will appear here with live previews.',
            )
          : Column(
              children: <Widget>[
                for (final Camera camera in items)
                  ListTile(
                    leading: const Icon(Icons.videocam),
                    title: Text(camera.name),
                    subtitle: Text(camera.streamUrl),
                    trailing: Icon(
                      camera.isOnline
                          ? Icons.wifi
                          : Icons.wifi_off,
                      color: camera.isOnline
                          ? AppColors.success
                          : AppColors.textOnDarkSecondary,
                    ),
                  ),
              ],
            ),
    );
  }
}
