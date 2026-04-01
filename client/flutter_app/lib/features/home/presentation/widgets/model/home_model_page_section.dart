part of '../../../home_page.dart';

extension _HomeModelPageSection on _HomePageState {
  Widget _buildModelPage(HomeThemeStyle theme) {
    return _buildModelChannelManager(theme);
  }

  Widget _buildModelChannelManager(HomeThemeStyle theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '模型渠道管理',
                      style: TextStyle(
                        color: theme.textMain,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '按已接入渠道展示模型，支持读取模型、连通性测试和删除。',
                      style: TextStyle(color: theme.textSub),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddModelChannelDialog(theme),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('添加模型渠道'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loadingModelChannels)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: theme.accentColor),
              ),
            )
          else if (_modelChannels.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.popupBg,
                border: Border.all(color: theme.panelEdge),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '暂无已接入渠道，请先添加模型渠道。',
                style: TextStyle(color: theme.textSub),
              ),
            )
          else
            ..._modelChannels.map(
              (_ModelChannel channel) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildModelChannelSection(theme, channel),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModelChannelSection(HomeThemeStyle theme, _ModelChannel channel) {
    final bool channelTesting = _testingModelKeys.any(
      (String key) => key.startsWith('${channel.id}/'),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      channel.name,
                      style: TextStyle(
                        color: theme.textMain,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${channel.type.label} · ${channel.apiBaseUrl}',
                      style: TextStyle(color: theme.textSub, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: channelTesting
                        ? null
                        : () => _testAllModelsInChannel(channel),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textMain,
                      side: BorderSide(color: theme.panelEdge),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    icon: channelTesting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.speed_rounded, size: 16),
                    label: const Text('一键测速'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => _showEditModelChannelDialog(channel, theme),
                    tooltip: '编辑渠道',
                    icon: const Icon(Icons.edit_outlined),
                    color: theme.textSub,
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => _deleteModelChannel(channel, theme),
                    tooltip: '删除渠道',
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: const Color(0xFFE07A82),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = constraints.maxWidth >= 1200
                  ? 4
                  : constraints.maxWidth >= 900
                      ? 3
                      : constraints.maxWidth >= 620
                          ? 2
                          : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: channel.models.length,
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: columns >= 4 ? 220 : 200,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.75,
                ),
                itemBuilder: (BuildContext context, int index) {
                  return _buildChannelModelCard(
                    theme,
                    channel,
                    channel.models[index],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChannelModelCard(
    HomeThemeStyle theme,
    _ModelChannel channel,
    _ModelChannelModel model,
  ) {
    final bool testing = _testingModelKeys.contains('${channel.id}/${model.name}');
    final (String statusText, Color statusColor) = _modelHealthStyle(model.status);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.panelColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.panelEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  model.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.textMain,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  testing ? '测试中' : statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            model.latencyMs == null ? '延迟：未测试' : '延迟：${model.latencyMs} ms',
            style: TextStyle(color: theme.textSub, fontSize: 11),
          ),
          const Spacer(),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: testing ? null : () => _testModel(channel.id, model.name),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.textMain,
                    side: BorderSide(color: theme.panelEdge),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                  ),
                  icon: testing
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.textMain,
                          ),
                        )
                      : const Icon(Icons.play_circle_outline_rounded, size: 16),
                  label: const Text('测试'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _deleteModelFromChannel(channel, model, theme),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFE07A82),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('删除'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  (String, Color) _modelHealthStyle(_ModelMonitorStatus status) {
    switch (status) {
      case _ModelMonitorStatus.normal:
        return ('可用', const Color(0xFF4AD79F));
      case _ModelMonitorStatus.warning:
        return ('待测', const Color(0xFFF5B85A));
      case _ModelMonitorStatus.down:
        return ('不可用', const Color(0xFFE07A82));
    }
  }
}

