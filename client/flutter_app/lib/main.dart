import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/storage/app_data_home.dart';
import 'core/utils/logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDataHome.ensureStandardLayout();
  logInfo('Startup data-home preload completed.', scope: 'bootstrap');
  runApp(const AideApp());
}
