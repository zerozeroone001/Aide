import 'package:flutter/material.dart';

import 'router.dart';
import 'theme.dart';

class AideApp extends StatelessWidget {
  const AideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aide Client',
      theme: buildTheme(),
      onGenerateRoute: onGenerateRoute,
      initialRoute: '/',
    );
  }
}
