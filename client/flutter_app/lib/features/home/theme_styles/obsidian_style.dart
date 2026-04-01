import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class ObsidianThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'obsidian';

  @override
  String get label => '黑曜石';

  @override
  Color get frameColor => const Color(0xFF17191D);

  @override
  Color get panelColor => const Color(0xFF1E2126);

  @override
  Color get panelEdge => const Color(0xFF343A42);

  @override
  Color get topBarColor => const Color(0xFF16191D);

  @override
  Color get textMain => const Color(0xFFF3F5F7);

  @override
  Color get textSub => const Color(0xFFAFB8C4);

  @override
  Color get selectedBg => const Color(0x1FD96B5A);

  @override
  Color get avatarBg => const Color(0xFFD96B5A);

  @override
  Color get popupBg => const Color(0xFF1E2126);

  @override
  Color get popupIcon => const Color(0xFFF1C4BC);

  @override
  Color get popupText => const Color(0xFFF3F5F7);

  @override
  Color get accentColor => const Color(0xFFD96B5A);
}

