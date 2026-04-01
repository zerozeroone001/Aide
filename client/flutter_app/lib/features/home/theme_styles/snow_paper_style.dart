import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class SnowPaperThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'snow_paper';

  @override
  String get label => '雪纸白';

  @override
  Color get frameColor => const Color(0xFFF7F8FA);

  @override
  Color get panelColor => const Color(0xFFFFFFFF);

  @override
  Color get panelEdge => const Color(0xFFE3E8EF);

  @override
  Color get topBarColor => const Color(0xFFF4F6FA);

  @override
  Color get textMain => const Color(0xFF2A313C);

  @override
  Color get textSub => const Color(0xFF6F7A89);

  @override
  Color get selectedBg => const Color(0x1F7C95B7);

  @override
  Color get avatarBg => const Color(0xFF8CA2C1);

  @override
  Color get popupBg => const Color(0xFFFFFFFF);

  @override
  Color get popupIcon => const Color(0xFF526173);

  @override
  Color get popupText => const Color(0xFF2A313C);

  @override
  Color get accentColor => const Color(0xFF7C95B7);
}

