part of '../../../home_page.dart';

extension _HomeModelPageSection on _HomePageState {
  Future<void> _openModelChannelUrl(String rawUrl) async {
    final String candidate = rawUrl.trim();
    if (candidate.isEmpty) {
      return;
    }

    final Uri? uri = Uri.tryParse(
        candidate.startsWith('http') ? candidate : 'https://$candidate');
    if (uri == null || uri.host.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('渠道地址格式无效，无法打开。')),
      );
      return;
    }

    try {
      if (Platform.isWindows) {
        await Process.run('cmd', <String>['/c', 'start', '', uri.toString()]);
      } else if (Platform.isMacOS) {
        await Process.run('open', <String>[uri.toString()]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', <String>[uri.toString()]);
      } else {
        throw UnsupportedError('当前平台暂不支持打开浏览器');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('打开浏览器失败：${uri.toString()}')),
      );
    }
  }

  Widget _buildChannelUrlLink(HomeThemeStyle theme, String url) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => unawaited(_openModelChannelUrl(url)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.accentColor,
                  fontSize: 12,
                  decoration: TextDecoration.underline,
                  decorationColor: theme.accentColor.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.open_in_new_rounded,
              size: 14,
              color: theme.accentColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChannelActionButton({
    required VoidCallback? onPressed,
    required String tooltip,
    required IconData icon,
    required Color color,
  }) {
    return MouseRegion(
      cursor: onPressed == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon),
        color: color,
      ),
    );
  }

  Widget _buildModelCardActions({
    required bool isSingleColumn,
    required Widget testButton,
    required Widget deleteButton,
  }) {
    if (isSingleColumn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(width: double.infinity, child: testButton),
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: deleteButton),
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: testButton),
        const SizedBox(width: 6),
        Expanded(child: deleteButton),
      ],
    );
  }

  String _modelCardHoverKey(_ModelChannel channel, _ModelChannelModel model) {
    return '${channel.id}/${model.name}';
  }

  Widget _buildModelCardStatusChip(
    Color statusColor,
    bool testing,
    String statusText,
  ) {
    return Container(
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
    );
  }

  Widget _buildModelCardHeader({
    required HomeThemeStyle theme,
    required String modelName,
    required Widget statusChip,
    required bool isSingleColumn,
  }) {
    if (isSingleColumn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            modelName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.textMain,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          statusChip,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            modelName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.textMain,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        statusChip,
      ],
    );
  }

  Color _modelCardBackgroundColor(
    HomeThemeStyle theme,
    Color statusColor,
    bool hovered,
  ) {
    final Color baseColor = hovered
        ? theme.selectedBg.withValues(alpha: 0.9)
        : theme.panelColor.withValues(alpha: 0.95);
    final Color tintColor =
        statusColor.withValues(alpha: hovered ? 0.14 : 0.08);
    return Color.alphaBlend(tintColor, baseColor);
  }

  Matrix4 _modelCardTransform(bool hovered) {
    return hovered
        ? (Matrix4.identity()..translateByDouble(0.0, -3.0, 0.0, 1.0))
        : Matrix4.identity();
  }

  BoxShadow _modelCardShadow(HomeThemeStyle theme, bool hovered) {
    return BoxShadow(
      color: hovered
          ? theme.accentColor.withValues(alpha: 0.16)
          : Colors.black.withValues(alpha: 0.06),
      blurRadius: hovered ? 18 : 8,
      offset: hovered ? const Offset(0, 10) : const Offset(0, 4),
    );
  }

  Widget _buildModelPage(HomeThemeStyle theme) {
    return _buildModelChannelManager(theme);
  }

  Widget _buildModelChannelManager(HomeThemeStyle theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool isCompactHeader = constraints.maxWidth < 760;
              final Widget titleBlock = Column(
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
              );
              final Widget addButton = FilledButton.icon(
                onPressed: () => _showAddModelChannelDialog(theme),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('添加模型渠道'),
              );

              if (isCompactHeader) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    titleBlock,
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: addButton),
                  ],
                );
              }

              return Row(
                children: <Widget>[
                  Expanded(child: titleBlock),
                  const SizedBox(width: 12),
                  addButton,
                ],
              );
            },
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

  Widget _buildModelChannelSection(
      HomeThemeStyle theme, _ModelChannel channel) {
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
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool isCompactHeader = constraints.maxWidth < 860;
              final Widget channelMeta = Column(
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '${channel.type.label} ·',
                        style: TextStyle(color: theme.textSub, fontSize: 12),
                      ),
                      _buildChannelUrlLink(theme, channel.apiBaseUrl),
                    ],
                  ),
                ],
              );
              final Widget channelActions = Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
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
                  _buildChannelActionButton(
                    onPressed: () =>
                        _showEditModelChannelDialog(channel, theme),
                    tooltip: '编辑渠道',
                    icon: Icons.edit_outlined,
                    color: theme.textSub,
                  ),
                  _buildChannelActionButton(
                    onPressed: () => _deleteModelChannel(channel, theme),
                    tooltip: '删除渠道',
                    icon: Icons.delete_outline_rounded,
                    color: const Color(0xFFE07A82),
                  ),
                ],
              );

              if (isCompactHeader) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    channelMeta,
                    const SizedBox(height: 10),
                    channelActions,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: channelMeta),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: channelActions,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              const double cardSpacing = 10;
              const double minCardWidth = 240;
              const double maxSingleColumnCardWidth = 420;
              final double availableWidth = constraints.maxWidth;
              final int preferredColumns = availableWidth >= 1200
                  ? 4
                  : availableWidth >= 900
                      ? 3
                      : availableWidth >= 620
                          ? 2
                          : 1;
              final int maxColumnsByMinWidth = math.max(
                1,
                ((availableWidth + cardSpacing) / (minCardWidth + cardSpacing))
                    .floor(),
              );
              final int columns =
                  math.min(preferredColumns, maxColumnsByMinWidth);
              final bool isSingleColumn = columns == 1;
              final double totalSpacing = (columns - 1) * cardSpacing;
              final double computedCardWidth =
                  (availableWidth - totalSpacing) / columns;
              final double singleColumnMinWidth = math.min(
                minCardWidth,
                availableWidth,
              );
              final double cardWidth = isSingleColumn
                  ? computedCardWidth
                      .clamp(singleColumnMinWidth, maxSingleColumnCardWidth)
                      .toDouble()
                  : computedCardWidth;

              // 这里改用 Wrap 而不是固定高度 Grid：
              // 1. 每列仍按断点保持统一宽度；
              // 2. 卡片高度可以随标题、状态和按钮内容自然增长；
              // 3. 小屏在单列模式下会自动回流，避免横向挤压按钮与状态标签。
              return Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  alignment: WrapAlignment.start,
                  runAlignment: WrapAlignment.start,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  spacing: cardSpacing,
                  runSpacing: cardSpacing,
                  children: channel.models
                      .map(
                        (_ModelChannelModel model) => SizedBox(
                          width: cardWidth,
                          child: _buildChannelModelCard(
                            theme,
                            channel,
                            model,
                            isSingleColumn: isSingleColumn,
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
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
    _ModelChannelModel model, {
    required bool isSingleColumn,
  }) {
    final bool testing =
        _testingModelKeys.contains('${channel.id}/${model.name}');
    final (String statusText, Color statusColor) =
        _modelHealthStyle(model.status);
    final String hoverKey = _modelCardHoverKey(channel, model);
    final bool hovered = _hoveredModelCardKey == hoverKey;
    final Widget statusChip = _buildModelCardStatusChip(
      statusColor,
      testing,
      statusText,
    );
    final Widget testButton = OutlinedButton.icon(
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
    );
    final Widget deleteButton = TextButton.icon(
      onPressed: () => _deleteModelFromChannel(channel, model, theme),
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFFE07A82),
        padding: const EdgeInsets.symmetric(vertical: 7),
      ),
      icon: const Icon(Icons.delete_outline_rounded, size: 16),
      label: const Text('删除'),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _setHoveredModelCardKey(hoverKey),
      onExit: (_) => _setHoveredModelCardKey(null),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        transform: _modelCardTransform(hovered),
        constraints: const BoxConstraints(minHeight: 110),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _modelCardBackgroundColor(theme, statusColor, hovered),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hovered
                ? theme.accentColor.withValues(alpha: 0.35)
                : theme.panelEdge,
          ),
          boxShadow: <BoxShadow>[_modelCardShadow(theme, hovered)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildModelCardHeader(
              theme: theme,
              modelName: model.name,
              statusChip: statusChip,
              isSingleColumn: isSingleColumn,
            ),
            const SizedBox(height: 6),
            Text(
              model.latencyMs == null ? '延迟：未测试' : '延迟：${model.latencyMs} ms',
              style: TextStyle(color: theme.textSub, fontSize: 11),
            ),
            const SizedBox(height: 10),
            _buildModelCardActions(
              isSingleColumn: isSingleColumn,
              testButton: testButton,
              deleteButton: deleteButton,
            ),
          ],
        ),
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
