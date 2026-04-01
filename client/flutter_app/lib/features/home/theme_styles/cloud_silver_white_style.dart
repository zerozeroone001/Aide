import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class CloudSilverWhiteThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'cloud_silver_white';

  @override
  String get label => '云朵银白';

  @override
  Color get frameColor => const Color(0xFFF3F6FA);

  @override
  Color get panelColor => const Color(0xFFFCFDFF);

  @override
  Color get panelEdge => const Color(0xFFDCE3EC);

  @override
  Color get topBarColor => const Color(0xFFEFF3F8);

  @override
  Color get textMain => const Color(0xFF283240);

  @override
  Color get textSub => const Color(0xFF6D7D90);

  @override
  Color get selectedBg => const Color(0x1F6FA1D8);

  @override
  Color get avatarBg => const Color(0xFF6FA1D8);

  @override
  Color get popupBg => const Color(0xFFFCFDFF);

  @override
  Color get popupIcon => const Color(0xFF4E6988);

  @override
  Color get popupText => const Color(0xFF283240);

  @override
  Color get accentColor => const Color(0xFF6FA1D8);
}

