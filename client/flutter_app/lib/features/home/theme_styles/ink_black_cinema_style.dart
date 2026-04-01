import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class InkBlackCinemaThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'ink_black_cinema';

  @override
  String get label => '墨黑影院';

  @override
  Color get frameColor => const Color(0xFF121315);

  @override
  Color get panelColor => const Color(0xFF191B1F);

  @override
  Color get panelEdge => const Color(0xFF31353C);

  @override
  Color get topBarColor => const Color(0xFF111316);

  @override
  Color get textMain => const Color(0xFFF6F1E9);

  @override
  Color get textSub => const Color(0xFFC2B4A0);

  @override
  Color get selectedBg => const Color(0x1FC8A16E);

  @override
  Color get avatarBg => const Color(0xFFC8A16E);

  @override
  Color get popupBg => const Color(0xFF191B1F);

  @override
  Color get popupIcon => const Color(0xFFE9D0AE);

  @override
  Color get popupText => const Color(0xFFF6F1E9);

  @override
  Color get accentColor => const Color(0xFFC8A16E);
}

