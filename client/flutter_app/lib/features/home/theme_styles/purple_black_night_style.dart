import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class PurpleBlackNightThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'purple_black_night';

  @override
  String get label => '紫黑夜幕';

  @override
  Color get frameColor => const Color(0xFF221C2D);

  @override
  Color get panelColor => const Color(0xFF2A2436);

  @override
  Color get panelEdge => const Color(0xFF433850);

  @override
  Color get topBarColor => const Color(0xFF211B2C);

  @override
  Color get textMain => const Color(0xFFF1EAFE);

  @override
  Color get textSub => const Color(0xFFB8A4D3);

  @override
  Color get selectedBg => const Color(0x1FC06BD9);

  @override
  Color get avatarBg => const Color(0xFFC06BD9);

  @override
  Color get popupBg => const Color(0xFF2A2436);

  @override
  Color get popupIcon => const Color(0xFFE8CBF4);

  @override
  Color get popupText => const Color(0xFFF1EAFE);

  @override
  Color get accentColor => const Color(0xFFC06BD9);
}

