import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shows a floating HomeCore snackbar with an optional leading icon.
void showAppSnack(
  BuildContext context,
  String message, {
  bool error = false,
  Duration duration = const Duration(seconds: 3),
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        content: Row(
          children: <Widget>[
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              color: error ? AppColors.danger : AppColors.success,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: AppColors.amber,
                onPressed: onAction ?? () {},
              ),
      ),
    );
}
