import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class DeepSeaGrayBlueThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'deep_sea_gray_blue';

  @override
  String get label => '深海灰蓝';

  @override
  Color get frameColor => const Color(0xFF27333D);

  @override
  Color get panelColor => const Color(0xFF2D3A46);

  @override
  Color get panelEdge => const Color(0xFF445464);

  @override
  Color get topBarColor => const Color(0xFF24303A);

  @override
  Color get textMain => const Color(0xFFE7F2FF);

  @override
  Color get textSub => const Color(0xFFA0B4C8);

  @override
  Color get selectedBg => const Color(0x1F3FA6C6);

  @override
  Color get avatarBg => const Color(0xFF3FA6C6);

  @override
  Color get popupBg => const Color(0xFF2D3A46);

  @override
  Color get popupIcon => const Color(0xFFC7E8F3);

  @override
  Color get popupText => const Color(0xFFE7F2FF);

  @override
  Color get accentColor => const Color(0xFF3FA6C6);
}

