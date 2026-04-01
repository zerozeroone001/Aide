part of '../../home_page.dart';

mixin _HomeAiProviderController on State<HomePage>, _HomeStateStore {
  Future<void> _loadAiProviderSettings() async {
    final List<AiProviderConfig> configs =
        await _aiProviderSettingsStore.loadProviderConfigs();
    final AiProviderType active =
        await _aiProviderSettingsStore.loadActiveProvider();
    final bool automationEnabled =
        await _aiProviderSettingsStore.loadAutomationEnabled();
    final String? apiKey =
        await _aiProviderSettingsStore.readProviderApiKey(active);

    if (!mounted) return;

    setState(() {
      _aiProviderConfigs = <AiProviderType, AiProviderConfig>{
        for (final AiProviderType type in AiProviderType.values)
          type: configs.firstWhere(
            (AiProviderConfig item) => item.type == type,
            orElse: () => AiProviderConfig.defaults(type),
          ),
      };
      _selectedAiProvider = active;
      _aiAutomationEnabled = automationEnabled;
      _syncAiControllers();
      _aiApiKeyController.text = apiKey ?? '';
    });
  }

  Future<void> _switchAiProvider(AiProviderType provider) async {
    final String? apiKey =
        await _aiProviderSettingsStore.readProviderApiKey(provider);
    if (!mounted) return;

    setState(() {
      _selectedAiProvider = provider;
      _syncAiControllers();
      _aiApiKeyController.text = apiKey ?? '';
    });
  }

  List<_AiDrivenModelOption> _aiDrivenModelOptions() {
    final List<_AiDrivenModelOption> options = <_AiDrivenModelOption>[];
    for (final _ModelChannel channel in _modelChannels) {
      final List<_ModelChannelModel> orderedModels = channel.models
          .where((_ModelChannelModel item) => item.name.trim().isNotEmpty)
          .toList(growable: false);
      orderedModels.sort((_ModelChannelModel a, _ModelChannelModel b) {
        final int statusDiff = _aiDrivenModelStatusPriority(a.status) -
            _aiDrivenModelStatusPriority(b.status);
        if (statusDiff != 0) return statusDiff;
        final int latencyA = a.latencyMs ?? 1 << 30;
        final int latencyB = b.latencyMs ?? 1 << 30;
        if (latencyA != latencyB) return latencyA - latencyB;
        return a.name.compareTo(b.name);
      });
      final List<_ModelChannelModel> healthy = orderedModels
          .where((_ModelChannelModel item) =>
              item.status != _ModelMonitorStatus.down)
          .toList(growable: false);
      final List<_ModelChannelModel> source =
          healthy.isNotEmpty ? healthy : orderedModels;
      for (final _ModelChannelModel item in source) {
        final String modelName = item.name.trim();
        if (modelName.isEmpty) continue;
        options.add(
          _AiDrivenModelOption(
            key: '${channel.id}::$modelName',
            channelId: channel.id,
            channelName: channel.name,
            channelType: channel.type,
            baseUrl: channel.apiBaseUrl,
            model: modelName,
          ),
        );
      }
    }
    return options;
  }

  int _aiDrivenModelStatusPriority(_ModelMonitorStatus status) {
    switch (status) {
      case _ModelMonitorStatus.normal:
        return 0;
      case _ModelMonitorStatus.warning:
        return 1;
      case _ModelMonitorStatus.down:
        return 2;
    }
  }

  String? _currentAiDrivenModelKey(List<_AiDrivenModelOption> options) {
    if (options.isEmpty) return null;
    final String model = _aiModelController.text.trim();
    final String normalizedBaseUrl =
        _normalizeAiBaseUrl(_aiBaseUrlController.text);
    if (model.isEmpty) return null;

    final _AiDrivenModelOption? exact =
        options.cast<_AiDrivenModelOption?>().firstWhere(
              (_AiDrivenModelOption? item) =>
                  item != null &&
                  item.model == model &&
                  _normalizeAiBaseUrl(item.baseUrl) == normalizedBaseUrl,
              orElse: () => null,
            );
    if (exact != null) {
      return exact.key;
    }

    final _AiDrivenModelOption? byModel =
        options.cast<_AiDrivenModelOption?>().firstWhere(
              (_AiDrivenModelOption? item) =>
                  item != null && item.model == model,
              orElse: () => null,
            );
    return byModel?.key;
  }

  Future<void> _selectAiDrivenModel(String optionKey) async {
    final _AiDrivenModelOption? option =
        _aiDrivenModelOptions().cast<_AiDrivenModelOption?>().firstWhere(
              (_AiDrivenModelOption? item) =>
                  item != null && item.key == optionKey,
              orElse: () => null,
            );
    if (option == null) return;

    if (mounted) {
      setState(() {
        _selectedAiProvider =
            _providerTypeForModelChannelType(option.channelType);
        _aiBaseUrlController.text = option.baseUrl;
        _aiModelController.text = option.model;
      });
    }

    final String? channelApiKey = await _secureStorageService
        .read('ai.model.channel.api_key.${option.channelId}');
    if (!mounted) return;
    setState(() {
      _aiApiKeyController.text = channelApiKey ?? '';
    });
  }

  Future<void> _syncAiDrivenModelWithChannels() async {
    final List<_AiDrivenModelOption> options = _aiDrivenModelOptions();
    if (options.isEmpty) return;
    final String? currentKey = _currentAiDrivenModelKey(options);
    if (currentKey != null) return;
    await _selectAiDrivenModel(options.first.key);
  }

  String _normalizeAiBaseUrl(String raw) {
    final String value = raw.trim();
    if (value.isEmpty) return '';
    if (value.endsWith('/')) {
      return value.substring(0, value.length - 1).toLowerCase();
    }
    return value.toLowerCase();
  }

  AiProviderType _providerTypeForModelChannelType(_ModelChannelType type) {
    switch (type) {
      case _ModelChannelType.anthropicClaude:
      case _ModelChannelType.awsClaude:
        return AiProviderType.anthropic;
      case _ModelChannelType.openAi:
        return AiProviderType.openai;
      default:
        return AiProviderType.custom;
    }
  }

  void _syncAiControllers() {
    final AiProviderConfig config = _currentAiConfig;
    _aiBaseUrlController.text = config.baseUrl;
    _aiModelController.text = config.model;
  }

  Future<void> _saveAiProviderSettings(HomeThemeStyle theme) async {
    final String baseUrl = _aiBaseUrlController.text.trim();
    final String model = _aiModelController.text.trim();
    final List<_AiDrivenModelOption> options = _aiDrivenModelOptions();
    final String? selectedKey = _currentAiDrivenModelKey(options);
    if (options.isNotEmpty && selectedKey == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请从已接入渠道中选择 AI 驱动模型')),
      );
      return;
    }
    if (baseUrl.isEmpty || model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写完整的 AI 配置（Base URL 与 Model）')),
      );
      return;
    }

    if (selectedKey != null) {
      final _AiDrivenModelOption? selectedOption =
          options.cast<_AiDrivenModelOption?>().firstWhere(
                (_AiDrivenModelOption? item) =>
                    item != null && item.key == selectedKey,
                orElse: () => null,
              );
      if (selectedOption != null) {
        final String channelApiKey = (await _secureStorageService.read(
                    'ai.model.channel.api_key.${selectedOption.channelId}'))
                ?.trim() ??
            '';
        if (channelApiKey.isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('当前 AI 驱动模型所属渠道未配置 API Key，请先在模型渠道管理中保存密钥'),
            ),
          );
          return;
        }
      }
    }

    setState(() {
      _savingAiSettings = true;
    });

    final AiProviderConfig nextConfig = _currentAiConfig.copyWith(
      baseUrl: baseUrl,
      model: model,
      enabled: _aiAutomationEnabled,
    );
    final Map<AiProviderType, AiProviderConfig> nextConfigs =
        Map<AiProviderType, AiProviderConfig>.from(_aiProviderConfigs)
          ..[_selectedAiProvider] = nextConfig;

    try {
      await _aiProviderSettingsStore.saveProviderConfigs(
        nextConfigs.values.toList(growable: false),
      );
      await _aiProviderSettingsStore.saveActiveProvider(_selectedAiProvider);
      await _aiProviderSettingsStore
          .saveAutomationEnabled(_aiAutomationEnabled);
      await _aiProviderSettingsStore.saveProviderApiKey(
        _selectedAiProvider,
        _aiApiKeyController.text,
      );

      if (!mounted) return;
      setState(() {
        _aiProviderConfigs = nextConfigs;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI 配置已保存（${_selectedAiProvider.label}）'),
          backgroundColor: theme.accentColor,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI 配置保存失败，请重试')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _savingAiSettings = false;
      });
    }
  }
}

class _AiDrivenModelOption {
  const _AiDrivenModelOption({
    required this.key,
    required this.channelId,
    required this.channelName,
    required this.channelType,
    required this.baseUrl,
    required this.model,
  });

  final String key;
  final String channelId;
  final String channelName;
  final _ModelChannelType channelType;
  final String baseUrl;
  final String model;
}
