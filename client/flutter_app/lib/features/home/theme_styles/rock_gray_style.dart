import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class RockGrayThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'rock_gray';

  @override
  String get label => '岩石灰';

  @override
  Color get frameColor => const Color(0xFFDCDEDF);

  @override
  Color get panelColor => const Color(0xFFE6E8E9);

  @override
  Color get panelEdge => const Color(0xFFB8BBBD);

  @override
  Color get topBarColor => const Color(0xFFD4D7D9);

  @override
  Color get textMain => const Color(0xFF272A2D);

  @override
  Color get textSub => const Color(0xFF5B6064);

  @override
  Color get selectedBg => const Color(0x1F7A8A75);

  @override
  Color get avatarBg => const Color(0xFF7A8A75);

  @override
  Color get popupBg => const Color(0xFFE6E8E9);

  @override
  Color get popupIcon => const Color(0xFF4D5B48);

  @override
  Color get popupText => const Color(0xFF272A2D);

  @override
  Color get accentColor => const Color(0xFF7A8A75);
}

