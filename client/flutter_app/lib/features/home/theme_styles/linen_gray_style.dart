import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class LinenGrayThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'linen_gray';

  @override
  String get label => '亚麻灰调';

  @override
  Color get frameColor => const Color(0xFFF1F1EF);

  @override
  Color get panelColor => const Color(0xFFF9F9F8);

  @override
  Color get panelEdge => const Color(0xFFD8D9D6);

  @override
  Color get topBarColor => const Color(0xFFEBECE9);

  @override
  Color get textMain => const Color(0xFF313231);

  @override
  Color get textSub => const Color(0xFF71736F);

  @override
  Color get selectedBg => const Color(0x1F7A8CA0);

  @override
  Color get avatarBg => const Color(0xFF7A8CA0);

  @override
  Color get popupBg => const Color(0xFFF9F9F8);

  @override
  Color get popupIcon => const Color(0xFF5A6572);

  @override
  Color get popupText => const Color(0xFF313231);

  @override
  Color get accentColor => const Color(0xFF7A8CA0);
}

