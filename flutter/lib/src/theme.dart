import 'package:flutter/widgets.dart';

/// What each app gives the player so it fits in: its accent (the web kit's `--accent`), the
/// colour of text on it, its muted text, and its typefaces. The rest is the player's own: white
/// controls on black, as on the web.
class PlayerKitTheme {
  const PlayerKitTheme({
    this.accent = const Color(0xFFFFFFFF),
    this.onAccent = const Color(0xFF000000),
    this.muted = const Color(0xFFAAAAAA),
    this.danger = const Color(0xFFFF6B6B),
    this.fontFamily,
    this.titleFontFamily,
  });

  final Color accent;
  final Color onAccent;
  final Color muted;
  final Color danger;
  final String? fontFamily;

  /// The title over the video; the body face when null.
  final String? titleFontFamily;
}
