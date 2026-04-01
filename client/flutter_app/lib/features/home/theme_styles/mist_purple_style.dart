import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class MistPurpleThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'mist_purple';

  @override
  String get label => '雾紫低饱和';

  @override
  Color get frameColor => const Color(0xFFF3F0F8);

  @override
  Color get panelColor => const Color(0xFFFBF8FF);

  @override
  Color get panelEdge => const Color(0xFFDCD2EA);

  @override
  Color get topBarColor => const Color(0xFFEEE9F6);

  @override
  Color get textMain => const Color(0xFF332D3E);

  @override
  Color get textSub => const Color(0xFF7A6E8E);

  @override
  Color get selectedBg => const Color(0x1F9A7BC7);

  @override
  Color get avatarBg => const Color(0xFF9A7BC7);

  @override
  Color get popupBg => const Color(0xFFFBF8FF);

  @override
  Color get popupIcon => const Color(0xFF6E5A8F);

  @override
  Color get popupText => const Color(0xFF332D3E);

  @override
  Color get accentColor => const Color(0xFF9A7BC7);
}

