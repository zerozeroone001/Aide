import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class SmokyCoalBrownThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'smoky_coal_brown';

  @override
  String get label => '烟煤棕';

  @override
  Color get frameColor => const Color(0xFF312824);

  @override
  Color get panelColor => const Color(0xFF3A2F2A);

  @override
  Color get panelEdge => const Color(0xFF5A4A43);

  @override
  Color get topBarColor => const Color(0xFF2D2420);

  @override
  Color get textMain => const Color(0xFFF6EDE8);

  @override
  Color get textSub => const Color(0xFFC5AFA2);

  @override
  Color get selectedBg => const Color(0x1FCB8D5A);

  @override
  Color get avatarBg => const Color(0xFFCB8D5A);

  @override
  Color get popupBg => const Color(0xFF3A2F2A);

  @override
  Color get popupIcon => const Color(0xFFF1C9AC);

  @override
  Color get popupText => const Color(0xFFF6EDE8);

  @override
  Color get accentColor => const Color(0xFFCB8D5A);
}

