import 'package:flutter/material.dart';

abstract class HomeThemeStyle {
  String get key;
  String get label;

  Color get frameColor;
  Color get panelColor;
  Color get panelEdge;
  Color get topBarColor;

  Color get textMain;
  Color get textSub;
  Color get selectedBg;

  Color get avatarBg;
  Color get popupBg;
  Color get popupIcon;
  Color get popupText;

  Color get accentColor;
}

