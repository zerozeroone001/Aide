import 'dart:convert';
import 'dart:io';

import '../../storage/app_data_home.dart';
import '../../storage/secure_storage.dart';
import '../models/ai_provider_config.dart';
import '../models/ai_provider_type.dart';

class AiProviderSettingsStore {
  static const String _providerConfigKey = 'ai.provider.configs';
  static const String _activeProviderKey = 'ai.provider.active';
  static const String _automationEnabledKey = 'ai.automation.enabled';
  static const String _settingsFileName = 'ai_provider_settings.json';
  static const List<String> _settingsFolder = <String>['config', 'system'];

  AiProviderSettingsStore({SecureStorageService? secureStorageService})
      : _secureStorageService = secureStorageService ?? SecureStorageService();

  final SecureStorageService _secureStorageService;

  List<AiProviderConfig> get _defaultConfigs {
    return AiProviderType.values
        .map(AiProviderConfig.defaults)
        .toList(growable: false);
  }

  Future<List<AiProviderConfig>> loadProviderConfigs() async {
    final Map<String, dynamic> filePayload = await _readSettingsFilePayload();
    final List<AiProviderConfig> parsedFromFile =
        _decodeConfigList(filePayload['provider_configs']);
    if (parsedFromFile.isNotEmpty) {
      return parsedFromFile;
    }

    final String? raw = await _secureStorageService.read(_providerConfigKey);
    if (raw == null || raw.isEmpty) {
      return _defaultConfigs;
    }

    try {
      final dynamic decoded = jsonDecode(raw);
      final List<AiProviderConfig> parsed = _decodeConfigList(decoded);
      if (parsed.isEmpty) {
        return _defaultConfigs;
      }
      await _mergeSettingsFile(providerConfigs: parsed);
      return parsed;
    } catch (_) {
      return _defaultConfigs;
    }
  }

  Future<void> saveProviderConfigs(List<AiProviderConfig> configs) async {
    final List<Map<String, dynamic>> serialized = configs
        .map((AiProviderConfig item) => item.toJson())
        .toList(growable: false);
    final String encoded = jsonEncode(serialized);
    final Map<String, dynamic> payload = await _readSettingsFilePayload();
    payload['schema_version'] = '1.0.0';
    payload['updated_at'] = DateTime.now().toIso8601String();
    payload['provider_configs'] = serialized;
    await _writeSettingsFilePayload(payload);
    await _secureStorageService.write(_providerConfigKey, encoded);
  }

  Future<AiProviderType> loadActiveProvider() async {
    final Map<String, dynamic> filePayload = await _readSettingsFilePayload();
    final String fileValue = filePayload['active_provider']?.toString() ?? '';
    if (fileValue.trim().isNotEmpty) {
      return AiProviderTypeX.fromStorageKey(fileValue);
    }

    final String? raw = await _secureStorageService.read(_activeProviderKey);
    if (raw == null || raw.isEmpty) {
      return AiProviderType.openai;
    }
    final AiProviderType resolved = AiProviderTypeX.fromStorageKey(raw);
    await _mergeSettingsFile(activeProvider: resolved);
    return resolved;
  }

  Future<void> saveActiveProvider(AiProviderType type) async {
    final Map<String, dynamic> payload = await _readSettingsFilePayload();
    payload['schema_version'] = '1.0.0';
    payload['updated_at'] = DateTime.now().toIso8601String();
    payload['active_provider'] = type.storageKey;
    await _writeSettingsFilePayload(payload);
    await _secureStorageService.write(_activeProviderKey, type.storageKey);
  }

  Future<bool> loadAutomationEnabled() async {
    final Map<String, dynamic> filePayload = await _readSettingsFilePayload();
    final dynamic rawFile = filePayload['automation_enabled'];
    if (rawFile is bool) {
      return rawFile;
    }
    if (rawFile is String && rawFile.trim().isNotEmpty) {
      return rawFile.toLowerCase() == 'true';
    }

    final String? raw = await _secureStorageService.read(_automationEnabledKey);
    final bool enabled = raw == 'true';
    await _mergeSettingsFile(automationEnabled: enabled);
    return enabled;
  }

  Future<void> saveAutomationEnabled(bool enabled) async {
    final Map<String, dynamic> payload = await _readSettingsFilePayload();
    payload['schema_version'] = '1.0.0';
    payload['updated_at'] = DateTime.now().toIso8601String();
    payload['automation_enabled'] = enabled;
    await _writeSettingsFilePayload(payload);
    await _secureStorageService.write(
        _automationEnabledKey, enabled.toString());
  }

  Future<String?> readProviderApiKey(AiProviderType type) {
    return _secureStorageService.read('ai.provider.api_key.${type.storageKey}');
  }

  Future<void> saveProviderApiKey(AiProviderType type, String apiKey) {
    final String trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      return _secureStorageService
          .delete('ai.provider.api_key.${type.storageKey}');
    }
    return _secureStorageService.write(
      'ai.provider.api_key.${type.storageKey}',
      trimmed,
    );
  }

  List<AiProviderConfig> _decodeConfigList(dynamic value) {
    if (value is! List<dynamic>) {
      return <AiProviderConfig>[];
    }
    return value
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (Map<dynamic, dynamic> entry) => AiProviderConfig.fromJson(
            entry.map(
              (dynamic key, dynamic item) =>
                  MapEntry<String, dynamic>(key.toString(), item),
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> _readSettingsFilePayload() async {
    try {
      final File file = await AppDataHome.ensureFile(
        directorySegments: _settingsFolder,
        fileName: _settingsFileName,
      );
      if (!await file.exists()) {
        return <String, dynamic>{};
      }
      final String raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return <String, dynamic>{};
      }
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<dynamic, dynamic>) {
        return <String, dynamic>{};
      }
      return decoded.map(
        (dynamic key, dynamic value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _writeSettingsFilePayload(Map<String, dynamic> payload) async {
    final File target = await AppDataHome.ensureFile(
      directorySegments: _settingsFolder,
      fileName: _settingsFileName,
    );
    final File tmp = File('${target.path}.tmp');
    await tmp.writeAsString(jsonEncode(payload), flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }

  Future<void> _mergeSettingsFile({
    List<AiProviderConfig>? providerConfigs,
    AiProviderType? activeProvider,
    bool? automationEnabled,
  }) async {
    if (providerConfigs == null &&
        activeProvider == null &&
        automationEnabled == null) {
      return;
    }
    try {
      final Map<String, dynamic> payload = await _readSettingsFilePayload();
      payload['schema_version'] = '1.0.0';
      payload['updated_at'] = DateTime.now().toIso8601String();
      if (providerConfigs != null) {
        payload['provider_configs'] = providerConfigs
            .map((AiProviderConfig item) => item.toJson())
            .toList(growable: false);
      }
      if (activeProvider != null) {
        payload['active_provider'] = activeProvider.storageKey;
      }
      if (automationEnabled != null) {
        payload['automation_enabled'] = automationEnabled;
      }
      await _writeSettingsFilePayload(payload);
    } catch (_) {
      // Keep legacy secure storage flow available even if file backup fails.
    }
  }
}
