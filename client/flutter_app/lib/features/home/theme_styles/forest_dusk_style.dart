import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class ForestDuskThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'forest_dusk';

  @override
  String get label => '森林暮色';

  @override
  Color get frameColor => const Color(0xFF25322F);

  @override
  Color get panelColor => const Color(0xFF2B3B37);

  @override
  Color get panelEdge => const Color(0xFF435A53);

  @override
  Color get topBarColor => const Color(0xFF243430);

  @override
  Color get textMain => const Color(0xFFE9F5EE);

  @override
  Color get textSub => const Color(0xFFA4C0B3);

  @override
  Color get selectedBg => const Color(0x1F4FB38A);

  @override
  Color get avatarBg => const Color(0xFF4FB38A);

  @override
  Color get popupBg => const Color(0xFF2B3B37);

  @override
  Color get popupIcon => const Color(0xFFCDE8DB);

  @override
  Color get popupText => const Color(0xFFE9F5EE);

  @override
  Color get accentColor => const Color(0xFF4FB38A);
}

