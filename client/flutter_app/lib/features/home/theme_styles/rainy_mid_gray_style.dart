import 'package:flutter/material.dart';

import 'home_theme_style.dart';

class RainyMidGrayThemeStyle implements HomeThemeStyle {
  @override
  String get key => 'rainy_mid_gray';

  @override
  String get label => '雨天中灰';

  @override
  Color get frameColor => const Color(0xFFE7EAEE);

  @override
  Color get panelColor => const Color(0xFFF1F3F6);

  @override
  Color get panelEdge => const Color(0xFFC9D0D9);

  @override
  Color get topBarColor => const Color(0xFFE0E5EB);

  @override
  Color get textMain => const Color(0xFF2D343D);

  @override
  Color get textSub => const Color(0xFF68717C);

  @override
  Color get selectedBg => const Color(0x1F63819D);

  @override
  Color get avatarBg => const Color(0xFF63819D);

  @override
  Color get popupBg => const Color(0xFFF1F3F6);

  @override
  Color get popupIcon => const Color(0xFF486176);

  @override
  Color get popupText => const Color(0xFF2D343D);

  @override
  Color get accentColor => const Color(0xFF63819D);
}

