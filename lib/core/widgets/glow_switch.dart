import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'haptics.dart';

/// Custom animated switch used on device tiles.
///
/// Emits `HapticFeedback.lightImpact()` on every tap (spec) and tints the
/// track + knob with the caller's accent (amber for bulbs, cyan for
/// sockets).
class GlowSwitch extends StatelessWidget {
  const GlowSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.accent = AppColors.amber,
    this.trackOnColor = AppColors.amberTrack,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color accent;

  /// Track color while ON (baked-alpha accent).
  final Color trackOnColor;
  final bool enabled;

  static const Size _trackSize = Size(52, 30);
  static const double _knobSize = 24;

  @override
  Widget build(BuildContext context) {
    final bool interactive = enabled && onChanged != null;

    return Semantics(
      button: true,
      toggled: value,
      enabled: interactive,
      label: 'Toggle',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: interactive
            ? () {
                Haptics.light();
                onChanged!.call(!value);
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: _trackSize.width,
          height: _trackSize.height,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value
                ? trackOnColor
                : AppColors.trackOff,
            borderRadius: BorderRadius.circular(_trackSize.height / 2),
            border: Border.all(
              color: value
                  ? accent
                  : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            alignment:
                value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: _knobSize,
              height: _knobSize,
              decoration: BoxDecoration(
                color: value ? accent : const Color(0xFF9AA4BC),
                shape: BoxShape.circle,
                boxShadow: value
                    ? <BoxShadow>[
                        BoxShadow(
                          color: accent,
                          blurRadius: 10,
                          spreadRadius: -2,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
