import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class CarbonMinimalThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'carbon_minimal';

  @override
  String get label => '碳灰极简';

  @override
  Color get frameColor => const Color(0xFF232629);

  @override
  Color get panelColor => const Color(0xFF2A2E32);

  @override
  Color get panelEdge => const Color(0xFF444A50);

  @override
  Color get topBarColor => const Color(0xFF22262A);

  @override
  Color get textMain => const Color(0xFFEDEFF1);

  @override
  Color get textSub => const Color(0xFFADB3BA);

  @override
  Color get selectedBg => const Color(0x1F2FC8AA);

  @override
  Color get avatarBg => const Color(0xFF2FC8AA);

  @override
  Color get popupBg => const Color(0xFF2A2E32);

  @override
  Color get popupIcon => const Color(0xFFC8F0E7);

  @override
  Color get popupText => const Color(0xFFEDEFF1);

  @override
  Color get accentColor => const Color(0xFF2FC8AA);
}

