import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class PureBlackContrastThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'pure_black_contrast';

  @override
  String get label => '纯黑高对比';

  @override
  Color get frameColor => const Color(0xFF0A0A0A);

  @override
  Color get panelColor => const Color(0xFF141414);

  @override
  Color get panelEdge => const Color(0xFF2B2B2B);

  @override
  Color get topBarColor => const Color(0xFF090909);

  @override
  Color get textMain => const Color(0xFFFFFFFF);

  @override
  Color get textSub => const Color(0xFFBFBFBF);

  @override
  Color get selectedBg => const Color(0x1F4BA3FF);

  @override
  Color get avatarBg => const Color(0xFF4BA3FF);

  @override
  Color get popupBg => const Color(0xFF141414);

  @override
  Color get popupIcon => const Color(0xFFCAE2FF);

  @override
  Color get popupText => const Color(0xFFFFFFFF);

  @override
  Color get accentColor => const Color(0xFF4BA3FF);
}

