import 'package:material_ui/material_ui.dart';

/// Palette tokens — the single source of truth for every colour in the app.
///
/// These values are the cinematic dark-Arthurian palette adopted for the design
/// system refresh (see `DESIGN_SYSTEM.md`). Nothing outside this file may hold
/// a raw colour value.
abstract final class AppColors {
  /// Primary background: near-black ink with the faintest cool cast.
  static const background = Color(0xFF0A0C10);

  /// Secondary background: raised areas behind cards and panels.
  static const backgroundSecondary = Color(0xFF101318);

  /// Panels, cards and input surfaces.
  static const surface = Color(0xFF171B21);

  /// A panel that needs to sit above another panel.
  static const surfaceRaised = Color(0xFF1E232B);

  /// Primary gold accent: actions, selected state, ornaments.
  static const gold = Color(0xFFC0A062);

  /// Light gold: highlights on gold surfaces and quiet accents.
  static const lightGold = Color(0xFFE0CB9A);

  /// Muted gold: supporting ornament that must not compete with [gold].
  static const mutedGold = Color(0xFF8A7446);

  /// Primary text.
  static const parchment = Color(0xFFF0EEE7);

  /// Secondary text: supporting sentences and labels.
  static const textSecondary = Color(0xFFB7BEC7);

  /// Muted text: captions, hints and disabled labels.
  static const mutedText = Color(0xFF858D98);

  /// Neutral: dividers of lesser weight, inactive indicators.
  static const neutral = Color(0xFF858D98);

  static const success = Color(0xFF4C9B78);
  static const danger = Color(0xFFB85C55);
  static const divider = Color(0xFF262C35);

  /// Deep red at the foot of a destructive button, so it reads as a surface
  /// rather than a flat block.
  static const dangerDeep = Color(0xFF7F3B37);

  /// Quest success: the blue field of a won quest's emblem, and the gold rim
  /// that lights it. Blue and gold together are the "held" pair on the board.
  static const questSuccess = Color(0xFF244866);
  static const questSuccessRim = Color(0xFF8DB6D8);

  /// Quest failure: the deep red field of a lost quest's emblem, and its rim.
  static const questFail = Color(0xFF57232A);
  static const questFailRim = Color(0xFFD08A86);

  /// An unreached quest: the unlit field behind a locked emblem.
  static const questLocked = Color(0xFF12161C);

  /// Hairline drawn on the top edge of a raised surface: a button, a card rim.
  static const hairline = Color(0x33F0EEE7);

  /// The same hairline at zero alpha, so a shine can fade out at both ends.
  static const hairlineFade = Color(0x00F0EEE7);

  /// Text/icon colour appropriate on top of gold surfaces.
  static const onGold = Color(0xFF0A0C10);

  /// Gold at 12% opacity — the single overlay used for press ripples, slider
  /// halos and other passive gold glows.
  static const goldOverlay = Color(0x1FC0A062);

  /// Legibility veil laid over cinematic artwork, top to bottom. The artwork
  /// stays visible near the top and fades into the background behind content.
  static const veilTop = Color(0x990A0C10);
  static const veilMiddle = Color(0xCC0A0C10);
  static const veilBottom = Color(0xF70A0C10);
}
