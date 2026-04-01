import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class FrostBlueMorningThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'frost_blue_morning';

  @override
  String get label => '霜蓝清晨';

  @override
  Color get frameColor => const Color(0xFFF0F5FB);

  @override
  Color get panelColor => const Color(0xFFFAFCFF);

  @override
  Color get panelEdge => const Color(0xFFD3E0F0);

  @override
  Color get topBarColor => const Color(0xFFEAF1FA);

  @override
  Color get textMain => const Color(0xFF263445);

  @override
  Color get textSub => const Color(0xFF6A7F9A);

  @override
  Color get selectedBg => const Color(0x1F6697CC);

  @override
  Color get avatarBg => const Color(0xFF6697CC);

  @override
  Color get popupBg => const Color(0xFFFAFCFF);

  @override
  Color get popupIcon => const Color(0xFF4A6F99);

  @override
  Color get popupText => const Color(0xFF263445);

  @override
  Color get accentColor => const Color(0xFF6697CC);
}

