import 'package:flutter/material.dart';

/// HomeCore design tokens.
///
/// Alpha variants are baked into hex literals (e.g. `0x59F59E0B` == 35%
/// amber) so the palette never depends on version-sensitive color APIs.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------- dark ----
  /// Deep midnight background (`#0A0E17`).
  static const Color darkBackground = Color(0xFF0A0E17);

  /// Elevated card surface (`#131B2E`).
  static const Color darkSurface = Color(0xFF131B2E);

  /// Slightly raised surface used for inputs and chips.
  static const Color darkSurfaceHigh = Color(0xFF1A2340);

  /// Hairline borders on dark surfaces.
  static const Color darkBorder = Color(0xFF24304F);

  static const Color textOnDark = Color(0xFFE8ECF6);
  static const Color textOnDarkSecondary = Color(0xFF8B94AB);

  // --------------------------------------------------------------- light ----
  static const Color lightBackground = Color(0xFFF4F6FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHigh = Color(0xFFEEF1F8);
  static const Color lightBorder = Color(0xFFE1E6F0);

  static const Color textOnLight = Color(0xFF10151F);
  static const Color textOnLightSecondary = Color(0xFF5C6577);

  // ------------------------------------------------------------- accents ----
  /// Warm amber/gold — active bulbs (`#F59E0B`).
  static const Color amber = Color(0xFFF59E0B);

  /// Electric cyan — active sockets (`#06B6D4`).
  static const Color cyan = Color(0xFF06B6D4);

  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFFBBF24);

  // -------------------------------------------------- baked alpha variants --
  // 35% / 16% / 8% amber.
  static const Color amberGlow = Color(0x59F59E0B);
  static const Color amberSoft = Color(0x29F59E0B);
  static const Color amberFaint = Color(0x14F59E0B);

  // 35% / 16% / 8% cyan.
  static const Color cyanGlow = Color(0x5906B6D4);
  static const Color cyanSoft = Color(0x2906B6D4);
  static const Color cyanFaint = Color(0x1406B6D4);

  // Danger / success glows.
  static const Color dangerSoft = Color(0x29EF4444);
  static const Color successSoft = Color(0x2922C55E);

  // ------------------------------------------------- switch track colors ---
  /// Neutral OFF track (visible on light & dark surfaces).
  static const Color trackOff = Color(0x2E3A4660);

  /// ~30% amber / cyan ON tracks.
  static const Color amberTrack = Color(0x4DF59E0B);
  static const Color cyanTrack = Color(0x4D06B6D4);

  /// Generic soft elevation shadow (25% black, baked alpha).
  static const Color shadowSoft = Color(0x40000000);

  /// Returns the accent color that represents a device type.
  static Color accentFor(DeviceAccent accent) {
    switch (accent) {
      case DeviceAccent.bulb:
        return amber;
      case DeviceAccent.socket:
        return cyan;
      case DeviceAccent.neutral:
        return textOnDarkSecondary;
    }
  }

  /// Returns the soft (16%) glow background for a device type.
  static Color softFor(DeviceAccent accent) {
    switch (accent) {
      case DeviceAccent.bulb:
        return amberSoft;
      case DeviceAccent.socket:
        return cyanSoft;
      case DeviceAccent.neutral:
        return const Color(0x148B94AB);
    }
  }

  /// Returns the 35% glow color for a device type.
  static Color glowFor(DeviceAccent accent) {
    switch (accent) {
      case DeviceAccent.bulb:
        return amberGlow;
      case DeviceAccent.socket:
        return cyanGlow;
      case DeviceAccent.neutral:
        return const Color(0x598B94AB);
    }
  }
}

/// Semantic accent used to color UI per device type.
enum DeviceAccent { bulb, socket, neutral }
