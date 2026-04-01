part of '../../../home_page.dart';

extension _HomeAiSettingsSection on _HomePageState {
  Widget _buildAiProviderSettingsCard(HomeThemeStyle theme) {
    final List<_AiDrivenModelOption> modelOptions = _aiDrivenModelOptions();
    final String? selectedModelKey = _currentAiDrivenModelKey(modelOptions);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'AI 接入与本地控制',
            style: TextStyle(
              color: theme.textMain,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '支持 OpenAI / Grok / Anthropic / OpenRouter / 自定义平台。配置会保存在本地设备。',
            style: TextStyle(color: theme.textSub, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _aiAutomationEnabled,
            onChanged: (bool value) {
              setState(() {
                _aiAutomationEnabled = value;
              });
            },
            title: Text(
              '启用 AI 驱动模式',
              style: TextStyle(color: theme.textMain),
            ),
            subtitle: Text(
              '开启后允许 AI 参与配置调整与自动流程。',
              style: TextStyle(color: theme.textSub),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<AiProviderType>(
            value: _selectedAiProvider,
            decoration: _settingsInputDecoration(
              theme,
              label: 'Provider',
              hint: '选择 AI 服务商',
              prefixIcon: Icons.hub_outlined,
            ),
            dropdownColor: theme.popupBg,
            style: TextStyle(color: theme.textMain),
            items: AiProviderType.values
                .map(
                  (AiProviderType item) => DropdownMenuItem<AiProviderType>(
                    value: item,
                    child: Text(item.label),
                  ),
                )
                .toList(growable: false),
            onChanged: (AiProviderType? value) {
              if (value == null) return;
              _switchAiProvider(value);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _aiBaseUrlController,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: 'Base URL',
              hint: '例如 https://api.openai.com',
              prefixIcon: Icons.link_rounded,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedModelKey,
            decoration: _settingsInputDecoration(
              theme,
              label: 'AI 驱动模型',
              hint: modelOptions.isEmpty ? '请先接入模型渠道' : '从已接入渠道中选择模型',
              prefixIcon: Icons.auto_awesome_rounded,
            ),
            dropdownColor: theme.popupBg,
            style: TextStyle(color: theme.textMain),
            items: modelOptions
                .map(
                  (_AiDrivenModelOption item) => DropdownMenuItem<String>(
                    value: item.key,
                    child: Text('${item.channelName} · ${item.model}'),
                  ),
                )
                .toList(growable: false),
            onChanged: modelOptions.isEmpty
                ? null
                : (String? value) {
                    if (value == null) return;
                    unawaited(_selectAiDrivenModel(value));
                  },
          ),
          if (modelOptions.isEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              '暂无已接入渠道，请先在“模型渠道管理”中添加渠道并读取模型。',
              style: TextStyle(color: theme.textSub, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _aiApiKeyController,
            obscureText: true,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: 'API Key',
              hint: '仅保存到本地安全存储',
              prefixIcon: Icons.vpn_key_outlined,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: _savingAiSettings
                    ? null
                    : () {
                        _saveAiProviderSettings(theme);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accentColor,
                  foregroundColor: theme.frameColor.computeLuminance() > 0.5
                      ? const Color(0xFF111318)
                      : Colors.white,
                ),
                icon: _savingAiSettings
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_as_outlined, size: 16),
                label: Text(_savingAiSettings ? '保存中...' : '保存 AI 配置'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
