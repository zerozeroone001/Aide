import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class AlmondCreamThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'almond_cream';

  @override
  String get label => '杏仁奶霜';

  @override
  Color get frameColor => const Color(0xFFFAF3E8);

  @override
  Color get panelColor => const Color(0xFFFFF9F0);

  @override
  Color get panelEdge => const Color(0xFFE9D8C0);

  @override
  Color get topBarColor => const Color(0xFFF7EBDC);

  @override
  Color get textMain => const Color(0xFF3A3129);

  @override
  Color get textSub => const Color(0xFF86705F);

  @override
  Color get selectedBg => const Color(0x1FB78563);

  @override
  Color get avatarBg => const Color(0xFFB78563);

  @override
  Color get popupBg => const Color(0xFFFFF9F0);

  @override
  Color get popupIcon => const Color(0xFF7B5E49);

  @override
  Color get popupText => const Color(0xFF3A3129);

  @override
  Color get accentColor => const Color(0xFFB78563);
}

