part of '../../../home_page.dart';

extension _HomeAssistantProfilePanel on _HomePageState {
  Widget _buildAssistantProfilePanel(HomeThemeStyle theme) {
    if (!_modelSelectionExists(_assistantChannelId, _assistantModel)) {
      final _ModelPickerSelection? fallback = _resolveModelPickerSelection(
        initialChannelId: _assistantChannelId,
        initialModel: _assistantModel,
      );
      if (fallback != null) {
        _assistantChannelId = '';
        _assistantModel = fallback.model;
      }
    }
    final _ModelPickerOption? selectedModelEntry =
        _assistantBestModelEntry(_assistantModel);
    final (String statusText, Color statusColor) = selectedModelEntry == null
        ? ('未测试', theme.textSub)
        : _modelHealthStyle(selectedModelEntry.status);
    final String latencyText = selectedModelEntry?.latencyMs == null
        ? '延迟：未测试'
        : '延迟：${selectedModelEntry!.latencyMs} ms';

    return Container(
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: theme.panelColor,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: theme.panelEdge)),
            ),
            child: Text(
              '\u7f16\u8f91\u52a9\u624b',
              style: TextStyle(
                  color: theme.textMain,
                  fontSize: 15,
                  fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextField(
                    controller: _assistantNicknameController,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(color: theme.textMain),
                    decoration:
                        _dialogInputDecoration(theme, label: '\u6635\u79f0'),
                  ),
                  const SizedBox(height: 10),
                  _buildAssistantAvatarEditor(theme),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: theme.popupBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.panelEdge),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '模型',
                                style: TextStyle(
                                  color: theme.textSub,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _assistantModel.trim().isEmpty
                                    ? '未选择模型'
                                    : '$_assistantModel（自动调度）',
                                style: TextStyle(
                                  color: theme.textMain,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color:
                                            statusColor.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    latencyText,
                                    style: TextStyle(
                                        color: theme.textSub, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: _modelChannels.isEmpty
                              ? null
                              : () async {
                                  final _ModelPickerSelection? selection =
                                      await _showSharedModelPickerDialog(
                                    theme: theme,
                                    title: '选择助手模型',
                                    initialChannelId: _assistantChannelId,
                                    initialModel: _assistantModel,
                                  );
                                  if (selection == null || !mounted) return;
                                  setState(() {
                                    _assistantChannelId = '';
                                    _assistantModel = selection.model;
                                  });
                                },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.textMain,
                            side: BorderSide(color: theme.panelEdge),
                          ),
                          icon: const Icon(Icons.tune_rounded, size: 16),
                          label: const Text('选择模型'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _assistantIdentityController,
                    minLines: 2,
                    maxLines: 4,
                    style: TextStyle(color: theme.textMain),
                    decoration: _dialogInputDecoration(theme, label: '身份设定'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _assistantAppearanceController,
                    minLines: 2,
                    maxLines: 3,
                    style: TextStyle(color: theme.textMain),
                    decoration: _dialogInputDecoration(theme,
                        label: '\u5916\u8c8c\u5f62\u8c61'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _assistantPersonalityController,
                    minLines: 2,
                    maxLines: 4,
                    style: TextStyle(color: theme.textMain),
                    decoration: _dialogInputDecoration(theme, label: '性格'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _assistantStyleController,
                    minLines: 3,
                    maxLines: 5,
                    style: TextStyle(color: theme.textMain),
                    decoration: _dialogInputDecoration(theme,
                        label: '\u4e2a\u6027 / \u5bf9\u8bdd\u98ce\u683c'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _assistantSystemPromptController,
                    minLines: 4,
                    maxLines: 8,
                    style: TextStyle(color: theme.textMain),
                    decoration: _dialogInputDecoration(theme, label: '系统提示词'),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _savingAssistantProfile
                          ? null
                          : () async {
                              if (!mounted) return;
                              setState(() => _savingAssistantProfile = true);
                              await _persistAssistantProfile();
                              if (!mounted) return;
                              setState(() {
                                _savingAssistantProfile = false;
                                _assistantProfilePanelCollapsed = true;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        '\u52a9\u624b\u914d\u7f6e\u5df2\u4fdd\u5b58')),
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.accentColor,
                        foregroundColor:
                            theme.frameColor.computeLuminance() > 0.5
                                ? const Color(0xFF101214)
                                : Colors.white,
                      ),
                      icon: _savingAssistantProfile
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.6,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.frameColor.computeLuminance() > 0.5
                                      ? const Color(0xFF101214)
                                      : Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(_savingAssistantProfile
                          ? '\u4fdd\u5b58\u4e2d...'
                          : '\u4fdd\u5b58\u914d\u7f6e'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssistantAvatarEditor(HomeThemeStyle theme) {
    final String nickname = _assistantNicknameController.text.trim().isEmpty
        ? '\u52a9\u7406'
        : _assistantNicknameController.text.trim();
    final String fallbackAvatar = nickname.substring(0, 1).toUpperCase();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.panelColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.panelEdge),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.avatarBg,
            backgroundImage: _assistantAvatarBytes == null
                ? null
                : MemoryImage(_assistantAvatarBytes!),
            child: _assistantAvatarBytes == null
                ? Text(
                    fallbackAvatar,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _assistantAvatarBytes == null
                  ? '\u672a\u8bbe\u7f6e\u5934\u50cf'
                  : '\u5df2\u8bbe\u7f6e\u5934\u50cf',
              style: TextStyle(
                  color: theme.textSub,
                  fontSize: 12,
                  fontWeight: FontWeight.w500),
            ),
          ),
          IconButton(
            onPressed: () async {
              final Uint8List? avatar = await _assistantPickSingleImage();
              if (avatar == null || !mounted) return;
              setState(() {
                _assistantAvatarBytes = avatar;
              });
            },
            icon: Icon(Icons.upload_rounded, color: theme.textMain, size: 18),
            tooltip: '\u4e0a\u4f20\u5934\u50cf',
          ),
          if (_assistantAvatarBytes != null)
            IconButton(
              onPressed: () {
                setState(() {
                  _assistantAvatarBytes = null;
                });
              },
              icon: Icon(Icons.close_rounded, color: theme.textSub, size: 16),
              tooltip: '\u6e05\u7a7a\u5934\u50cf',
            ),
        ],
      ),
    );
  }

  _ModelPickerOption? _assistantBestModelEntry(String modelName) {
    final String targetModel = modelName.trim();
    if (targetModel.isEmpty) return null;
    return _modelPickerOptionByModel(
      targetModel,
      preferredChannelId: _assistantChannelId,
    );
  }
}
