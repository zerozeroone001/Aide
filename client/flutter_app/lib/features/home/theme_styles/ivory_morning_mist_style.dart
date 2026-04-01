import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class IvoryMorningMistThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'ivory_morning_mist';

  @override
  String get label => '象牙晨雾';

  @override
  Color get frameColor => const Color(0xFFFAF8F2);

  @override
  Color get panelColor => const Color(0xFFFFFCF4);

  @override
  Color get panelEdge => const Color(0xFFE7DFCD);

  @override
  Color get topBarColor => const Color(0xFFF7F2E6);

  @override
  Color get textMain => const Color(0xFF37332C);

  @override
  Color get textSub => const Color(0xFF7D7568);

  @override
  Color get selectedBg => const Color(0x1F7FA68A);

  @override
  Color get avatarBg => const Color(0xFF7FA68A);

  @override
  Color get popupBg => const Color(0xFFFFFCF4);

  @override
  Color get popupIcon => const Color(0xFF5A6D5F);

  @override
  Color get popupText => const Color(0xFF37332C);

  @override
  Color get accentColor => const Color(0xFF7FA68A);
}

