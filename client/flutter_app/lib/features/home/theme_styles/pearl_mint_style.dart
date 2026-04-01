import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class PearlMintThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'pearl_mint';

  @override
  String get label => '珍珠薄荷';

  @override
  Color get frameColor => const Color(0xFFF1F8F5);

  @override
  Color get panelColor => const Color(0xFFFAFFFC);

  @override
  Color get panelEdge => const Color(0xFFD3E8DF);

  @override
  Color get topBarColor => const Color(0xFFEBF6F1);

  @override
  Color get textMain => const Color(0xFF243831);

  @override
  Color get textSub => const Color(0xFF648277);

  @override
  Color get selectedBg => const Color(0x1F57B88C);

  @override
  Color get avatarBg => const Color(0xFF57B88C);

  @override
  Color get popupBg => const Color(0xFFFAFFFC);

  @override
  Color get popupIcon => const Color(0xFF3E8A6C);

  @override
  Color get popupText => const Color(0xFF243831);

  @override
  Color get accentColor => const Color(0xFF57B88C);
}

