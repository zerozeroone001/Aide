import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../storage/app_data_home.dart';

void logInfo(String msg, {String scope = 'app'}) {
  unawaited(
    _appendSystemLog(
      level: 'INFO',
      scope: scope,
      message: msg,
    ),
  );
}

void logWarn(String msg, {String scope = 'app'}) {
  unawaited(
    _appendSystemLog(
      level: 'WARN',
      scope: scope,
      message: msg,
    ),
  );
}

void logError(
  String msg, {
  String scope = 'app',
  Object? error,
  StackTrace? stackTrace,
}) {
  final String details = <String>[
    msg,
    if (error != null) 'error=$error',
    if (stackTrace != null) 'stack=$stackTrace',
  ].join(' | ');
  unawaited(
    _appendSystemLog(
      level: 'ERROR',
      scope: scope,
      message: details,
    ),
  );
}

Future<void> logTokenRequest({
  required String provider,
  required String model,
  required bool stream,
  required int inputMessageCount,
  required int inputChars,
  required int outputChars,
  required int durationMs,
  required bool success,
  String? error,
}) async {
  try {
    final DateTime now = DateTime.now();
    final File file = await AppDataHome.ensureFile(
      directorySegments: <String>['logs', 'token'],
      fileName: '${_dateText(now)}.ndjson',
    );
    final Map<String, dynamic> payload = <String, dynamic>{
      'ts': now.toIso8601String(),
      'provider': provider,
      'model': model,
      'stream': stream,
      'input_message_count': inputMessageCount,
      'input_chars': inputChars,
      'output_chars': outputChars,
      'duration_ms': durationMs,
      'success': success,
      if (error != null && error.trim().isNotEmpty) 'error': error.trim(),
    };
    await file.writeAsString(
      '${jsonEncode(payload)}\n',
      mode: FileMode.append,
      flush: true,
    );
  } catch (_) {
    // Avoid throwing from logger.
  }
}

Future<void> _appendSystemLog({
  required String level,
  required String scope,
  required String message,
}) async {
  try {
    final DateTime now = DateTime.now();
    final File file = await AppDataHome.ensureFile(
      directorySegments: <String>['logs', 'system'],
      fileName: '${_dateText(now)}.log',
    );
    final String line =
        '[${now.toIso8601String()}][$level][$scope] ${message.trim()}\n';
    await file.writeAsString(
      line,
      mode: FileMode.append,
      flush: true,
    );
  } catch (_) {
    // Avoid throwing from logger.
  }
}

String _dateText(DateTime value) {
  final String year = value.year.toString().padLeft(4, '0');
  final String month = value.month.toString().padLeft(2, '0');
  final String day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
