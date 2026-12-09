import 'package:flutter/services.dart';

/// Central place for haptic feedback so every interactive control in
/// HomeCore feels consistent (spec: light impact on every switch tap).
class Haptics {
  Haptics._();

  static void light() => HapticFeedback.lightImpact();

  static void medium() => HapticFeedback.mediumImpact();

  static void selection() => HapticFeedback.selectionClick();
}
