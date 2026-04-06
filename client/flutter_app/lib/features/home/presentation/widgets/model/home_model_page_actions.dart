part of '../../../home_page.dart';

extension _HomeModelPageActions on _HomePageState {
  Future<void> _showAddModelChannelDialog(HomeThemeStyle theme) async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController apiKeyController = TextEditingController();
    final TextEditingController baseUrlController =
        TextEditingController(text: 'https://api.newapi.pro');
    _ModelChannelType selectedType = _ModelChannelType.openAi;
    List<String> fetchedModels = <String>[];
    final Set<String> selectedModels = <String>{};
    bool loadingModels = false;
    bool testingSelectedModel = false;
    bool submitting = false;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final Size viewport = MediaQuery.sizeOf(context);
            final double dialogWidth =
                (viewport.width - 32).clamp(320.0, 760.0).toDouble();
            final double dialogMaxHeight = viewport.height * 0.9;
            return Dialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.panelEdge),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: dialogWidth,
                  maxHeight: dialogMaxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '添加模型渠道',
                          style: TextStyle(
                            color: theme.textMain,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<_ModelChannelType>(
                          value: selectedType,
                          decoration: _settingsInputDecoration(
                            theme,
                            label: '类型',
                            hint: '选择渠道类型',
                            prefixIcon: Icons.widgets_outlined,
                          ),
                          dropdownColor: theme.popupBg,
                          style: TextStyle(color: theme.textMain),
                          items: _ModelChannelType.values
                              .map(
                                (_ModelChannelType item) =>
                                    DropdownMenuItem<_ModelChannelType>(
                                  value: item,
                                  child: Text(item.label),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (_ModelChannelType? value) {
                            if (value == null) return;
                            setModalState(() {
                              selectedType = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: nameController,
                          style: TextStyle(color: theme.textMain),
                          decoration: _settingsInputDecoration(
                            theme,
                            label: '名称',
                            hint: '输入渠道名称',
                            prefixIcon: Icons.badge_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: apiKeyController,
                          obscureText: true,
                          style: TextStyle(color: theme.textMain),
                          decoration: _settingsInputDecoration(
                            theme,
                            label: '密钥',
                            hint: '输入 API Key',
                            prefixIcon: Icons.vpn_key_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: baseUrlController,
                          style: TextStyle(color: theme.textMain),
                          decoration: _settingsInputDecoration(
                            theme,
                            label: 'API 地址',
                            hint: '例如 https://api.newapi.pro',
                            prefixIcon: Icons.link_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            OutlinedButton.icon(
                              onPressed: loadingModels
                                  ? null
                                  : () async {
                                      final String baseUrl =
                                          baseUrlController.text.trim();
                                      final String apiKey =
                                          apiKeyController.text.trim();
                                      if (baseUrl.isEmpty || apiKey.isEmpty) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text('请先填写 API 地址和密钥')),
                                        );
                                        return;
                                      }
                                      setModalState(() {
                                        loadingModels = true;
                                      });
                                      try {
                                        final List<String> models =
                                            await _fetchModelsFromEndpoint(
                                          baseUrl: baseUrl,
                                          apiKey: apiKey,
                                          channelType: selectedType,
                                        );
                                        setModalState(() {
                                          fetchedModels = models;
                                          selectedModels
                                            ..clear()
                                            ..addAll(models);
                                        });
                                        if (models.isEmpty && mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                                content:
                                                    Text('未读取到模型，请检查配置或接口返回')),
                                          );
                                        }
                                      } catch (error) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content:
                                                    Text('读取模型失败: $error')),
                                          );
                                        }
                                      } finally {
                                        setModalState(() {
                                          loadingModels = false;
                                        });
                                      }
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.textMain,
                                side: BorderSide(color: theme.panelEdge),
                              ),
                              icon: loadingModels
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.download_rounded,
                                      size: 16),
                              label: const Text('读取模型'),
                            ),
                            OutlinedButton.icon(
                              onPressed: loadingModels ||
                                      testingSelectedModel ||
                                      selectedModels.isEmpty
                                  ? null
                                  : () async {
                                      setModalState(() {
                                        testingSelectedModel = true;
                                      });
                                      try {
                                        final Map<String, dynamic> probe =
                                            await _probeModelAvailability(
                                          baseUrl:
                                              baseUrlController.text.trim(),
                                          apiKey: apiKeyController.text.trim(),
                                          model: selectedModels.first,
                                          channelType: selectedType,
                                        );
                                        if (!mounted) return;
                                        final _ModelMonitorStatus status =
                                            probe['status']
                                                as _ModelMonitorStatus;
                                        final String msg = status ==
                                                _ModelMonitorStatus.normal
                                            ? '模型 ${selectedModels.first} 可用，延迟 ${probe['latencyMs']} ms'
                                            : '模型 ${selectedModels.first} 不可用: ${probe['message']}\n请求地址: ${probe['requestUrl'] ?? '-'}';
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(content: Text(msg)),
                                        );
                                      } finally {
                                        setModalState(() {
                                          testingSelectedModel = false;
                                        });
                                      }
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.textMain,
                                side: BorderSide(color: theme.panelEdge),
                              ),
                              icon: testingSelectedModel
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.bolt_rounded, size: 16),
                              label: const Text('测试模型'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 240),
                          decoration: BoxDecoration(
                            color: theme.panelColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.panelEdge),
                          ),
                          child: fetchedModels.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      '读取后在此选择要添加的模型',
                                      style: TextStyle(color: theme.textSub),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: fetchedModels.length,
                                  itemBuilder:
                                      (BuildContext context, int index) {
                                    final String item = fetchedModels[index];
                                    final bool selected =
                                        selectedModels.contains(item);
                                    return CheckboxListTile(
                                      value: selected,
                                      activeColor: theme.accentColor,
                                      title: Text(item,
                                          style:
                                              TextStyle(color: theme.textMain)),
                                      onChanged: (bool? value) {
                                        setModalState(() {
                                          if (value == true) {
                                            selectedModels.add(item);
                                          } else {
                                            selectedModels.remove(item);
                                          }
                                        });
                                      },
                                    );
                                  },
                                ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            TextButton(
                              onPressed: submitting
                                  ? null
                                  : () => Navigator.of(dialogContext).pop(),
                              child: const Text('取消'),
                            ),
                            FilledButton(
                              onPressed: submitting
                                  ? null
                                  : () async {
                                      final String name =
                                          nameController.text.trim();
                                      final String apiKey =
                                          apiKeyController.text.trim();
                                      final String baseUrl = _normalizeBaseUrl(
                                          baseUrlController.text);
                                      if (name.isEmpty ||
                                          apiKey.isEmpty ||
                                          baseUrl.isEmpty) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content:
                                                  Text('请完整填写名称、密钥和 API 地址')),
                                        );
                                        return;
                                      }
                                      if (selectedModels.isEmpty) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text('请至少选择一个模型')),
                                        );
                                        return;
                                      }

                                      setModalState(() {
                                        submitting = true;
                                      });

                                      final String channelId =
                                          'channel_${DateTime.now().microsecondsSinceEpoch}';
                                      final _ModelChannel channel =
                                          _ModelChannel(
                                        id: channelId,
                                        type: selectedType,
                                        name: name,
                                        apiBaseUrl: baseUrl,
                                        models: selectedModels
                                            .map(
                                              (String item) =>
                                                  _ModelChannelModel(
                                                name: item,
                                                status:
                                                    _ModelMonitorStatus.warning,
                                              ),
                                            )
                                            .toList(growable: false),
                                      );

                                      setState(() {
                                        _modelChannels = <_ModelChannel>[
                                          channel,
                                          ..._modelChannels
                                        ];
                                      });
                                      await _saveModelChannelApiKey(
                                          channelId, apiKey);
                                      await _persistModelChannels();

                                      if (!mounted) return;
                                      Navigator.of(dialogContext).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text('模型渠道已添加')),
                                      );
                                    },
                              child: submitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Text('添加模型'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    apiKeyController.dispose();
    baseUrlController.dispose();
  }

  Future<void> _showEditModelChannelDialog(
    _ModelChannel channel,
    HomeThemeStyle theme,
  ) async {
    final TextEditingController nameController =
        TextEditingController(text: channel.name);
    final TextEditingController baseUrlController =
        TextEditingController(text: channel.apiBaseUrl);
    final String? existingApiKey = await _readModelChannelApiKey(channel.id);
    final TextEditingController apiKeyController =
        TextEditingController(text: existingApiKey ?? '');
    _ModelChannelType selectedType = channel.type;
    bool submitting = false;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final Size viewport = MediaQuery.sizeOf(context);
            final double dialogWidth =
                (viewport.width - 32).clamp(320.0, 620.0).toDouble();
            final double dialogMaxHeight = viewport.height * 0.9;
            return Dialog(
              backgroundColor: theme.popupBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.panelEdge),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: dialogWidth,
                  maxHeight: dialogMaxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '编辑模型渠道',
                          style: TextStyle(
                            color: theme.textMain,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<_ModelChannelType>(
                          value: selectedType,
                          decoration: _settingsInputDecoration(
                            theme,
                            label: '类型',
                            hint: '选择渠道类型',
                            prefixIcon: Icons.widgets_outlined,
                          ),
                          dropdownColor: theme.popupBg,
                          style: TextStyle(color: theme.textMain),
                          items: _ModelChannelType.values
                              .map(
                                (_ModelChannelType item) =>
                                    DropdownMenuItem<_ModelChannelType>(
                                  value: item,
                                  child: Text(item.label),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (_ModelChannelType? value) {
                            if (value == null) return;
                            setModalState(() {
                              selectedType = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: nameController,
                          style: TextStyle(color: theme.textMain),
                          decoration: _settingsInputDecoration(
                            theme,
                            label: '名称',
                            hint: '输入渠道名称',
                            prefixIcon: Icons.badge_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: apiKeyController,
                          obscureText: true,
                          style: TextStyle(color: theme.textMain),
                          decoration: _settingsInputDecoration(
                            theme,
                            label: '密钥',
                            hint: '留空表示清除密钥',
                            prefixIcon: Icons.vpn_key_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: baseUrlController,
                          style: TextStyle(color: theme.textMain),
                          decoration: _settingsInputDecoration(
                            theme,
                            label: 'API 地址',
                            hint: '例如 https://api.newapi.pro',
                            prefixIcon: Icons.link_rounded,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            TextButton(
                              onPressed: submitting
                                  ? null
                                  : () => Navigator.of(dialogContext).pop(),
                              child: const Text('取消'),
                            ),
                            FilledButton(
                              onPressed: submitting
                                  ? null
                                  : () async {
                                      final String nextName =
                                          nameController.text.trim();
                                      final String nextBaseUrl =
                                          _normalizeBaseUrl(
                                              baseUrlController.text);
                                      if (nextName.isEmpty ||
                                          nextBaseUrl.isEmpty) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text('请完整填写名称和 API 地址')),
                                        );
                                        return;
                                      }

                                      final int channelIndex =
                                          _modelChannels.indexWhere(
                                        (_ModelChannel item) =>
                                            item.id == channel.id,
                                      );
                                      if (channelIndex < 0) {
                                        if (!mounted) return;
                                        Navigator.of(dialogContext).pop();
                                        return;
                                      }

                                      setModalState(() {
                                        submitting = true;
                                      });

                                      setState(() {
                                        final List<_ModelChannel> nextChannels =
                                            List<_ModelChannel>.from(
                                                _modelChannels);
                                        nextChannels[channelIndex] =
                                            nextChannels[channelIndex].copyWith(
                                          type: selectedType,
                                          name: nextName,
                                          apiBaseUrl: nextBaseUrl,
                                        );
                                        _modelChannels = nextChannels;
                                      });

                                      await _saveModelChannelApiKey(
                                        channel.id,
                                        apiKeyController.text,
                                      );
                                      await _persistModelChannels();

                                      if (!mounted) return;
                                      Navigator.of(dialogContext).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text('模型渠道已更新')),
                                      );
                                    },
                              child: submitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Text('保存'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    baseUrlController.dispose();
    apiKeyController.dispose();
  }

  Future<void> _testModel(String channelId, String modelName) async {
    await _runSingleModelTest(
      channelId: channelId,
      modelName: modelName,
      showResultSnackBar: true,
    );
  }

  Future<void> _testAllModelsInChannel(_ModelChannel channel) async {
    final int channelIndex = _modelChannels
        .indexWhere((_ModelChannel item) => item.id == channel.id);
    if (channelIndex < 0) return;

    final _ModelChannel latestChannel = _modelChannels[channelIndex];
    final List<_ModelChannelModel> models =
        List<_ModelChannelModel>.from(latestChannel.models);
    if (models.isEmpty) return;

    final String? apiKey = await _readModelChannelApiKey(channel.id);
    if (apiKey == null || apiKey.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('渠道 ${latestChannel.name} 缺少密钥，无法测速')),
      );
      return;
    }

    // 真实推理探测比读取模型列表更容易触发限流，这里降低并发批次。
    const int batchSize = 4;
    int successCount = 0;
    int failedCount = 0;

    for (int start = 0; start < models.length; start += batchSize) {
      final int end = math.min(start + batchSize, models.length);
      final List<_ModelChannelModel> batch = models.sublist(start, end);

      final List<_ModelMonitorStatus?> statuses = await Future.wait(
        batch.map(
          (_ModelChannelModel model) => _runSingleModelTest(
            channelId: channel.id,
            modelName: model.name,
            showResultSnackBar: false,
            apiKeyOverride: apiKey,
            persistResult: false,
          ),
        ),
      );

      for (final _ModelMonitorStatus? status in statuses) {
        if (status == null) continue;
        if (status == _ModelMonitorStatus.normal) {
          successCount++;
        } else {
          failedCount++;
        }
      }
    }

    await _persistModelChannels();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '渠道 ${latestChannel.name} 测速完成：成功 $successCount，失败 $failedCount，总计 ${models.length}（并发分批：每批最多 4 个）',
        ),
      ),
    );
  }

  Future<_ModelMonitorStatus?> _runSingleModelTest({
    required String channelId,
    required String modelName,
    required bool showResultSnackBar,
    String? apiKeyOverride,
    bool persistResult = true,
  }) async {
    final int channelIndex =
        _modelChannels.indexWhere((_ModelChannel item) => item.id == channelId);
    if (channelIndex < 0) return null;

    final _ModelChannel channel = _modelChannels[channelIndex];
    final int modelIndex = channel.models
        .indexWhere((_ModelChannelModel item) => item.name == modelName);
    if (modelIndex < 0) return null;

    final String key = '$channelId/$modelName';
    setState(() {
      _testingModelKeys.add(key);
    });

    _ModelMonitorStatus? resolvedStatus;
    try {
      final String apiKey =
          (apiKeyOverride ?? await _readModelChannelApiKey(channelId) ?? '')
              .trim();
      if (apiKey.isEmpty) {
        if (mounted && showResultSnackBar) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('渠道 ${channel.name} 缺少密钥，无法测试')),
          );
        }
        return null;
      }

      final Map<String, dynamic> result = await _probeModelAvailability(
        baseUrl: channel.apiBaseUrl,
        apiKey: apiKey,
        model: modelName,
        channelType: channel.type,
      );
      final _ModelMonitorStatus status =
          result['status'] as _ModelMonitorStatus;
      final int? latencyMs = result['latencyMs'] as int?;
      final String message = result['message']?.toString() ?? '';
      final String requestUrl = result['requestUrl']?.toString() ?? '-';
      resolvedStatus = status;

      if (!mounted) return resolvedStatus;
      setState(() {
        final int latestChannelIndex = _modelChannels
            .indexWhere((_ModelChannel item) => item.id == channelId);
        if (latestChannelIndex < 0) return;

        final List<_ModelChannel> nextChannels =
            List<_ModelChannel>.from(_modelChannels);
        final _ModelChannel latestChannel = nextChannels[latestChannelIndex];
        final int latestModelIndex = latestChannel.models
            .indexWhere((_ModelChannelModel item) => item.name == modelName);
        if (latestModelIndex < 0) return;

        final List<_ModelChannelModel> nextModels =
            List<_ModelChannelModel>.from(latestChannel.models);
        nextModels[latestModelIndex] = nextModels[latestModelIndex].copyWith(
          status: status,
          latencyMs: latencyMs,
          clearLatency: latencyMs == null,
        );
        nextChannels[latestChannelIndex] =
            latestChannel.copyWith(models: nextModels);
        _modelChannels = nextChannels;
      });

      if (persistResult) {
        await _persistModelChannels();
      }

      if (!mounted || !showResultSnackBar) return resolvedStatus;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == _ModelMonitorStatus.normal
                ? '模型 $modelName 连通性正常，延迟 ${latencyMs ?? '-'} ms'
                : '模型 $modelName 连通性失败: $message\n请求地址: $requestUrl',
          ),
        ),
      );
      return resolvedStatus;
    } finally {
      if (!mounted) return resolvedStatus;
      setState(() {
        _testingModelKeys.remove(key);
      });
    }
  }

  Future<void> _deleteModelFromChannel(
    _ModelChannel channel,
    _ModelChannelModel model,
    HomeThemeStyle theme,
  ) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: theme.popupBg,
          title: Text('删除模型', style: TextStyle(color: theme.textMain)),
          content: Text(
            '确认从渠道 ${channel.name} 删除模型 ${model.name} 吗？',
            style: TextStyle(color: theme.textSub),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
    if (sure != true) return;

    final int channelIndex = _modelChannels
        .indexWhere((_ModelChannel item) => item.id == channel.id);
    if (channelIndex < 0) return;

    final List<_ModelChannelModel> nextModels =
        List<_ModelChannelModel>.from(_modelChannels[channelIndex].models)
          ..removeWhere((_ModelChannelModel item) => item.name == model.name);

    setState(() {
      final List<_ModelChannel> nextChannels =
          List<_ModelChannel>.from(_modelChannels);
      if (nextModels.isEmpty) {
        nextChannels.removeAt(channelIndex);
      } else {
        nextChannels[channelIndex] =
            nextChannels[channelIndex].copyWith(models: nextModels);
      }
      _modelChannels = nextChannels;
    });

    if (nextModels.isEmpty) {
      await _deleteModelChannelApiKey(channel.id);
    }
    await _persistModelChannels();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('模型已删除')),
    );
  }

  Future<void> _deleteModelChannel(
    _ModelChannel channel,
    HomeThemeStyle theme,
  ) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: theme.popupBg,
          title: Text('删除渠道', style: TextStyle(color: theme.textMain)),
          content: Text(
            '确认删除渠道 ${channel.name} 及其所有模型吗？',
            style: TextStyle(color: theme.textSub),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
    if (sure != true) return;

    setState(() {
      _modelChannels.removeWhere((_ModelChannel item) => item.id == channel.id);
    });
    await _deleteModelChannelApiKey(channel.id);
    await _persistModelChannels();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('模型渠道已删除')),
    );
  }
}
