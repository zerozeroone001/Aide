import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class LightSandGoldThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'light_sand_gold';

  @override
  String get label => '浅沙米金';

  @override
  Color get frameColor => const Color(0xFFF7F0E3);

  @override
  Color get panelColor => const Color(0xFFFFF8EC);

  @override
  Color get panelEdge => const Color(0xFFE3D3B7);

  @override
  Color get topBarColor => const Color(0xFFF3E8D5);

  @override
  Color get textMain => const Color(0xFF3A3126);

  @override
  Color get textSub => const Color(0xFF89745C);

  @override
  Color get selectedBg => const Color(0x1FCB8E56);

  @override
  Color get avatarBg => const Color(0xFFCB8E56);

  @override
  Color get popupBg => const Color(0xFFFFF8EC);

  @override
  Color get popupIcon => const Color(0xFF8B6544);

  @override
  Color get popupText => const Color(0xFF3A3126);

  @override
  Color get accentColor => const Color(0xFFCB8E56);
}

