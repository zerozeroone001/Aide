import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class BlueBlackBusinessThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'blue_black_business';

  @override
  String get label => '蓝黑商务';

  @override
  Color get frameColor => const Color(0xFF1A2130);

  @override
  Color get panelColor => const Color(0xFF222B3B);

  @override
  Color get panelEdge => const Color(0xFF38455A);

  @override
  Color get topBarColor => const Color(0xFF192130);

  @override
  Color get textMain => const Color(0xFFEAF2FF);

  @override
  Color get textSub => const Color(0xFFA6B5CD);

  @override
  Color get selectedBg => const Color(0x1F4F86D8);

  @override
  Color get avatarBg => const Color(0xFF4F86D8);

  @override
  Color get popupBg => const Color(0xFF222B3B);

  @override
  Color get popupIcon => const Color(0xFFD0E1FF);

  @override
  Color get popupText => const Color(0xFFEAF2FF);

  @override
  Color get accentColor => const Color(0xFF4F86D8);
}

