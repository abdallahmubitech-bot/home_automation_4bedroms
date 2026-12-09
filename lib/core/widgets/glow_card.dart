import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Elevated card with an optional animated colored glow — the signature
/// HomeCore building block for device tiles and quick-action chips.
class GlowCard extends StatelessWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.glowColor,
    this.borderColor,
    this.borderRadius = 20,
    this.duration = const Duration(milliseconds: 320),
    this.elevation = 0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;

  /// When non-null a soft outer glow of this color is rendered.
  final Color? glowColor;

  /// Hairline border (use for selection / active states).
  final Color? borderColor;
  final double borderRadius;
  final Duration duration;
  final double elevation;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<BoxShadow>? shadows = glowColor == null
        ? (elevation > 0
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.shadowSoft,
                  blurRadius: elevation * 4,
                  offset: Offset(0, elevation),
                ),
              ]
            : null)
        : <BoxShadow>[
            BoxShadow(
              color: glowColor!,
              blurRadius: 26,
              spreadRadius: -4,
            ),
          ];

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: backgroundColor ?? scheme.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? Colors.transparent,
          width: 1.2,
        ),
        boxShadow: shadows,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
