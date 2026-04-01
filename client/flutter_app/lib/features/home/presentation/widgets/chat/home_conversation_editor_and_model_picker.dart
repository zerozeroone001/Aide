part of '../../../home_page.dart';

extension _HomeConversationSectionEditorAndModelPicker on _HomePageState {
  Widget _buildAgentEditorCard({
    required int keySeed,
    required HomeThemeStyle theme,
    required _NewAgentDraft draft,
    required Future<void> Function(_NewAgentDraft draft) onPickModel,
    required Future<void> Function(_NewAgentDraft draft) onPickAvatar,
    required Future<void> Function(_NewAgentDraft draft) onPickSkills,
    required VoidCallback onAvatarCleared,
  }) {
    if (!_modelSelectionExists(draft.provider, draft.model)) {
      final _ModelPickerSelection? fallback = _resolveModelPickerSelection(
        initialChannelId: draft.provider,
        initialModel: draft.model,
      );
      if (fallback != null) {
        draft.provider = fallback.channelId;
        draft.model = fallback.model;
      }
    }
    final _ModelChannelModel? selectedModelEntry = _channelModelBySelection(
      draft.provider,
      draft.model,
    );
    final (String statusText, Color statusColor) = selectedModelEntry == null
        ? ('未测试', theme.textSub)
        : _modelHealthStyle(selectedModelEntry.status);
    final String latencyText = selectedModelEntry?.latencyMs == null
        ? '延迟：未测试'
        : '延迟：${selectedModelEntry!.latencyMs} ms';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: theme.panelColor,
          border: Border.all(color: theme.panelEdge),
          borderRadius: BorderRadius.circular(12)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Agent 编辑',
                style: TextStyle(
                    color: theme.textMain, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(children: <Widget>[
              Expanded(
                flex: 3,
                child: TextFormField(
                  key: ValueKey<String>('agent_name_$keySeed'),
                  initialValue: draft.name,
                  onChanged: (String v) => draft.name = v,
                  style: TextStyle(color: theme.textMain),
                  decoration: _dialogInputDecoration(theme, label: 'Agent 名称'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                      color: theme.popupBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.panelEdge)),
                  child: Row(children: <Widget>[
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: theme.avatarBg,
                      backgroundImage: draft.avatarImageBytes == null
                          ? null
                          : MemoryImage(draft.avatarImageBytes!),
                      child: draft.avatarImageBytes == null
                          ? Text(
                              draft.avatar.trim().isEmpty
                                  ? 'A'
                                  : draft.avatar
                                      .trim()
                                      .substring(0, 1)
                                      .toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700))
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(
                            draft.avatarImageBytes == null ? '上传头像' : '已上传头像',
                            style:
                                TextStyle(color: theme.textSub, fontSize: 12))),
                    IconButton(
                        onPressed: () => onPickAvatar(draft),
                        icon: Icon(Icons.upload_rounded,
                            color: theme.textMain, size: 18)),
                    if (draft.avatarImageBytes != null)
                      IconButton(
                          onPressed: onAvatarCleared,
                          icon: Icon(Icons.close_rounded,
                              color: theme.textSub, size: 16)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                          draft.model.trim().isEmpty
                              ? '未选择模型'
                              : '${_channelName(draft.provider)} 路 ${draft.model}',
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
                                color: statusColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: statusColor.withValues(alpha: 0.45),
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
                              style:
                                  TextStyle(color: theme.textSub, fontSize: 11),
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
                        : () => onPickModel(draft),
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
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.popupBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.panelEdge),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      draft.skillNames.isEmpty
                          ? '未绑定技能'
                          : '技能：${draft.skillNames.join('、')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: theme.textSub, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => onPickSkills(draft),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textMain,
                      side: BorderSide(color: theme.panelEdge),
                    ),
                    icon: const Icon(Icons.extension_rounded, size: 16),
                    label: const Text('选择技能'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: ValueKey<String>('agent_duty_$keySeed'),
              initialValue: draft.duty,
              onChanged: (String v) => draft.duty = v,
              style: TextStyle(color: theme.textMain),
              decoration: _dialogInputDecoration(theme, label: '角色'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: ValueKey<String>('agent_prompt_$keySeed'),
              initialValue: draft.prompt,
              onChanged: (String v) => draft.prompt = v,
              minLines: 2,
              maxLines: 4,
              style: TextStyle(color: theme.textMain),
              decoration: _dialogInputDecoration(theme, label: '提示词'),
            ),
          ]),
    );
  }

  Future<void> _retestModelsForChannelSilently(String channelId) async {
    final _ModelChannel? channel =
        _modelChannels.cast<_ModelChannel?>().firstWhere(
              (_ModelChannel? item) => item?.id == channelId,
              orElse: () => null,
            );
    if (channel == null) return;
    final String apiKey =
        (await _readModelChannelApiKey(channel.id) ?? '').trim();
    if (apiKey.isEmpty) return;

    for (final _ModelChannelModel model in channel.models) {
      await _runSingleModelTest(
        channelId: channel.id,
        modelName: model.name,
        showResultSnackBar: false,
        apiKeyOverride: apiKey,
        persistResult: false,
      );
    }
    await _persistModelChannels();
  }

  Future<void> _retestAllModelsSilently() async {
    for (final _ModelChannel channel in _modelChannels) {
      await _retestModelsForChannelSilently(channel.id);
    }
  }

  _ModelChannel? _modelChannelById(String channelId) {
    if (channelId.trim().isEmpty) return null;
    return _modelChannels.cast<_ModelChannel?>().firstWhere(
          (_ModelChannel? item) => item?.id == channelId,
          orElse: () => null,
        );
  }

  _ModelChannelModel? _channelModelBySelection(String channelId, String model) {
    final _ModelChannel? channel = _modelChannelById(channelId);
    if (channel == null) return null;
    final String targetModel = model.trim();
    if (targetModel.isEmpty) return null;
    return channel.models.cast<_ModelChannelModel?>().firstWhere(
          (_ModelChannelModel? item) =>
              item != null && item.name.trim() == targetModel,
          orElse: () => null,
        );
  }

  bool _modelSelectionExists(String channelId, String model) {
    return _channelModelBySelection(channelId, model) != null;
  }

  _ModelPickerSelection? _resolveModelPickerSelection({
    required String initialChannelId,
    required String initialModel,
  }) {
    if (_modelChannels.isEmpty) return null;
    final String modelName = initialModel.trim();
    final String channelId = initialChannelId.trim().isEmpty
        ? ''
        : _normalizeProvider(initialChannelId);

    if (modelName.isNotEmpty && channelId.isNotEmpty) {
      final _ModelChannelModel? exact = _channelModelBySelection(
        channelId,
        modelName,
      );
      if (exact != null) {
        return _ModelPickerSelection(channelId: channelId, model: exact.name);
      }
    }

    if (modelName.isNotEmpty) {
      for (final _ModelChannel channel in _modelChannels) {
        final _ModelChannelModel? found =
            _channelModelBySelection(channel.id, modelName);
        if (found != null) {
          return _ModelPickerSelection(
              channelId: channel.id, model: found.name);
        }
      }
    }

    for (final _ModelChannel channel in _modelChannels) {
      for (final _ModelChannelModel model in channel.models) {
        if (model.name.trim().isEmpty) continue;
        return _ModelPickerSelection(channelId: channel.id, model: model.name);
      }
    }
    return null;
  }

  Future<_ModelPickerSelection?> _showSharedModelPickerDialog({
    required HomeThemeStyle theme,
    required String title,
    required String initialChannelId,
    required String initialModel,
  }) {
    final _ModelPickerSelection? initialSelection =
        _resolveModelPickerSelection(
      initialChannelId: initialChannelId,
      initialModel: initialModel,
    );

    return showDialog<_ModelPickerSelection>(
      context: context,
      builder: (BuildContext dialogContext) {
        String selectedChannelId = initialSelection?.channelId ?? '';
        String selectedModel = initialSelection?.model ?? '';
        bool testingAll = false;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            final List<_ModelPickerSelection> options = _modelChannels
                .expand(
                  (_ModelChannel channel) => channel.models
                      .where((_ModelChannelModel item) =>
                          item.name.trim().isNotEmpty)
                      .map(
                        (_ModelChannelModel model) => _ModelPickerSelection(
                          channelId: channel.id,
                          model: model.name,
                        ),
                      ),
                )
                .toList(growable: false);

            return Dialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.panelEdge),
              ),
              child: SizedBox(
                width: 980,
                height: 700,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: theme.textMain,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: testingAll
                                ? null
                                : () async {
                                    setDialogState(() => testingAll = true);
                                    await _retestAllModelsSilently();
                                    if (!mounted) return;
                                    setDialogState(() => testingAll = false);
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.textMain,
                              side: BorderSide(color: theme.panelEdge),
                            ),
                            icon: testingAll
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.speed_rounded, size: 16),
                            label: const Text('重新测试延迟'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        options.isEmpty
                            ? '暂无可用模型'
                            : '已接入模型 ${options.length} 个，点击卡片选择',
                        style: TextStyle(color: theme.textSub, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: options.isEmpty
                            ? Center(
                                child: Text(
                                  '请先在模型页面接入渠道并读取模型',
                                  style: TextStyle(color: theme.textSub),
                                ),
                              )
                            : LayoutBuilder(
                                builder: (BuildContext context,
                                    BoxConstraints constraints) {
                                  final double maxWidth = constraints.maxWidth;
                                  final int crossAxisCount = maxWidth >= 1200
                                      ? 4
                                      : (maxWidth >= 900
                                          ? 3
                                          : (maxWidth >= 560 ? 2 : 1));
                                  final double childAspectRatio =
                                      crossAxisCount == 1
                                          ? 3.4
                                          : (crossAxisCount == 2 ? 2.35 : 2.0);

                                  return GridView.builder(
                                    itemCount: options.length,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      mainAxisSpacing: 10,
                                      crossAxisSpacing: 10,
                                      childAspectRatio: childAspectRatio,
                                    ),
                                    itemBuilder:
                                        (BuildContext context, int index) {
                                      final _ModelPickerSelection option =
                                          options[index];
                                      final _ModelChannelModel? modelEntry =
                                          _channelModelBySelection(
                                        option.channelId,
                                        option.model,
                                      );
                                      final bool selected = selectedChannelId ==
                                              option.channelId &&
                                          selectedModel == option.model;
                                      final bool testing =
                                          _testingModelKeys.contains(
                                        '${option.channelId}/${option.model}',
                                      );
                                      final (
                                        String statusText,
                                        Color statusColor
                                      ) = modelEntry == null
                                          ? ('未测试', theme.textSub)
                                          : _modelHealthStyle(
                                              modelEntry.status);

                                      return InkWell(
                                        onTap: () {
                                          setDialogState(() {
                                            selectedChannelId =
                                                option.channelId;
                                            selectedModel = option.model;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: theme.panelColor,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: selected
                                                  ? theme.accentColor
                                                  : theme.panelEdge,
                                              width: selected ? 1.5 : 1,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Row(
                                                children: <Widget>[
                                                  Expanded(
                                                    child: Text(
                                                      option.model,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: theme.textMain,
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Icon(
                                                    selected
                                                        ? Icons
                                                            .check_circle_rounded
                                                        : Icons
                                                            .radio_button_unchecked_rounded,
                                                    color: selected
                                                        ? theme.accentColor
                                                        : theme.textSub,
                                                    size: 18,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                _channelName(option.channelId),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: theme.textSub,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: <Widget>[
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: statusColor
                                                          .withValues(
                                                              alpha: 0.14),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                      border: Border.all(
                                                        color: statusColor
                                                            .withValues(
                                                                alpha: 0.45),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      testing
                                                          ? '测试中'
                                                          : statusText,
                                                      style: TextStyle(
                                                        color: statusColor,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      modelEntry?.latencyMs ==
                                                              null
                                                          ? '延迟：未测试'
                                                          : '延迟：${modelEntry!.latencyMs} ms',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: theme.textSub,
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const Spacer(),
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: OutlinedButton.icon(
                                                  onPressed: testing
                                                      ? null
                                                      : () async {
                                                          await _runSingleModelTest(
                                                            channelId: option
                                                                .channelId,
                                                            modelName:
                                                                option.model,
                                                            showResultSnackBar:
                                                                false,
                                                          );
                                                          if (!mounted) return;
                                                          setDialogState(() {});
                                                        },
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        theme.textMain,
                                                    side: BorderSide(
                                                        color: theme.panelEdge),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.refresh_rounded,
                                                    size: 14,
                                                  ),
                                                  label: const Text('重测'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            child: Text('取消',
                                style: TextStyle(color: theme.textSub)),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: selectedModel.trim().isEmpty
                                ? null
                                : () {
                                    Navigator.of(dialogContext).pop(
                                      _ModelPickerSelection(
                                        channelId: selectedChannelId,
                                        model: selectedModel,
                                      ),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.accentColor,
                              foregroundColor:
                                  theme.frameColor.computeLuminance() > 0.5
                                      ? const Color(0xFF101214)
                                      : Colors.white,
                            ),
                            child: const Text('确定'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _dialogInputDecoration(HomeThemeStyle theme,
      {required String label}) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(color: theme.textSub),
      filled: true,
      fillColor: theme.popupBg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.panelEdge)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.accentColor)),
    );
  }

  String _normalizeProvider(String raw) {
    if (_modelChannels.isEmpty) return '';
    final String value = raw.trim();
    if (value.isEmpty) return _modelChannels.first.id;

    final _ModelChannel? byId = _modelChannels
        .cast<_ModelChannel?>()
        .firstWhere((_ModelChannel? e) => e?.id == value, orElse: () => null);
    if (byId != null) return byId.id;

    final String lower = value.toLowerCase();
    final _ModelChannel? byName =
        _modelChannels.cast<_ModelChannel?>().firstWhere(
              (_ModelChannel? e) =>
                  e != null &&
                  (e.name.toLowerCase() == lower ||
                      e.type.label.toLowerCase() == lower),
              orElse: () => null,
            );
    if (byName != null) return byName.id;

    final _ModelChannel? fuzzy =
        _modelChannels.cast<_ModelChannel?>().firstWhere(
      (_ModelChannel? e) {
        if (e == null) return false;
        final String n = e.name.toLowerCase();
        final String t = e.type.label.toLowerCase();
        return n.contains(lower) || t.contains(lower);
      },
      orElse: () => null,
    );
    return fuzzy?.id ?? _modelChannels.first.id;
  }

  String _channelName(String id) {
    final _ModelChannel? c = _modelChannels
        .cast<_ModelChannel?>()
        .firstWhere((_ModelChannel? e) => e?.id == id, orElse: () => null);
    return c?.name ?? id;
  }
}

class _ModelPickerSelection {
  const _ModelPickerSelection({
    required this.channelId,
    required this.model,
  });

  final String channelId;
  final String model;
}
