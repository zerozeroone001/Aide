part of '../../../../home_page.dart';

Widget _buildDashboardModelMonitorPanel(_HomePageState state, HomeThemeStyle theme) {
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
              child: Text(
                '模型健康监控',
                style: TextStyle(
                  color: theme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: state._checkingModelHealth
                  ? null
                  : () => _runDashboardModelCheck(state, theme),
              icon: state._checkingModelHealth
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.health_and_safety_rounded, size: 18),
              label: Text(state._checkingModelHealth ? '检查中...' : '执行健康检查'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            if (constraints.maxWidth < 980) {
              return Column(
                children: <Widget>[
                  _buildDashboardModelMonitorTable(state, theme),
                  const SizedBox(height: 12),
                  _buildDashboardModelPieCard(state, theme, '模型调用占比', _modelShares),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(flex: 6, child: _buildDashboardModelMonitorTable(state, theme)),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: _buildDashboardModelPieCard(state, theme, '模型调用占比', _modelShares),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        _buildDashboardTokenUsageTrendPanel(state, theme),
      ],
    ),
  );
}

Widget _buildDashboardModelMonitorTable(_HomePageState state, HomeThemeStyle theme) {
  return LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final int columns = constraints.maxWidth >= 1200
          ? 4
          : constraints.maxWidth >= 900
              ? 3
              : constraints.maxWidth >= 620
                  ? 2
                  : 1;
      final double cardWidth =
          (constraints.maxWidth - (columns - 1) * 10) / columns;

      return Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          alignment: WrapAlignment.start,
          runAlignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.start,
          spacing: 10,
          runSpacing: 10,
          children: state._modelMonitorItems
              .map(
                (item) => SizedBox(
                  width: cardWidth,
                  child: _buildDashboardModelTile(state, theme, item),
                ),
              )
              .toList(growable: false),
        ),
      );
    },
  );
}

Widget _buildDashboardModelTile(
  _HomePageState state,
  HomeThemeStyle theme,
  _ModelMonitorItem item,
) {
  final (String statusLabel, Color statusColor) = _dashboardMonitorStatusView(item.status);
  final (Color brand, String svg) = _dashboardProviderVisual(item.provider);
  return Container(
    constraints: const BoxConstraints(minHeight: 92),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    decoration: BoxDecoration(
      color: brand.withValues(alpha: 0.12),
      border: Border.all(color: brand.withValues(alpha: 0.35)),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: brand.withValues(alpha: 0.22),
                shape: BoxShape.circle,
                border: Border.all(color: brand.withValues(alpha: 0.45)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: SvgPicture.string(svg, width: 14, height: 14),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.provider,
                style: TextStyle(
                  color: theme.textMain,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          item.model,
          style: TextStyle(
            color: theme.textMain,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            Text(
              '${item.latencyMs} ms',
              style: TextStyle(color: theme.textSub, fontSize: 12),
            ),
          ],
        ),
      ],
    ),
  );
}

(Color, String) _dashboardProviderVisual(String provider) {
  switch (provider.toLowerCase()) {
    case 'anthropic':
      return (const Color(0xFFD07A2D), _dashboardAnthropicSvg);
    case 'openai':
      return (const Color(0xFF10A37F), _dashboardOpenAiSvg);
    case 'google':
      return (const Color(0xFF1A73E8), _dashboardGeminiSvg);
    case 'xai':
      return (const Color(0xFF6E6E73), _dashboardXAiSvg);
    case 'deepseek':
      return (const Color(0xFF4D6BFE), _dashboardDeepSeekSvg);
    case 'qwen':
      return (const Color(0xFF5A58F8), _dashboardQwenSvg);
    default:
      return (const Color(0xFF6AA6D8), _dashboardDefaultModelSvg);
  }
}

const String _dashboardAnthropicSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <g fill="#D07A2D">
    <rect x="11" y="1.5" width="2" height="6"/>
    <rect x="11" y="16.5" width="2" height="6"/>
    <rect x="1.5" y="11" width="6" height="2"/>
    <rect x="16.5" y="11" width="6" height="2"/>
    <rect x="4.1" y="4.1" width="2" height="5.2" transform="rotate(-45 5.1 6.7)"/>
    <rect x="17.9" y="14.7" width="2" height="5.2" transform="rotate(-45 18.9 17.3)"/>
    <rect x="14.7" y="4.1" width="5.2" height="2" transform="rotate(-45 17.3 5.1)"/>
    <rect x="4.1" y="17.9" width="5.2" height="2" transform="rotate(-45 6.7 18.9)"/>
  </g>
</svg>
''';

const String _dashboardOpenAiSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <g fill="none" stroke="#10A37F" stroke-width="1.8" stroke-linecap="round">
    <path d="M12 3.3a4.2 4.2 0 0 1 3.6 2.1l2.8 4.8a4.2 4.2 0 0 1 0 4.2l-2.8 4.8A4.2 4.2 0 0 1 12 21.3"/>
    <path d="M12 3.3a4.2 4.2 0 0 0-3.6 2.1l-2.8 4.8a4.2 4.2 0 0 0 0 4.2l2.8 4.8A4.2 4.2 0 0 0 12 21.3"/>
    <path d="M5.3 8.2h13.4M5.3 15.8h13.4"/>
  </g>
</svg>
''';

const String _dashboardGeminiSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <polygon points="12,2.4 14.9,9.1 12,15.7 9.1,9.1" fill="#4285F4"/>
  <polygon points="12,2.4 18.6,9.1 12,12.0 9.1,9.1" fill="#34A853" fill-opacity="0.9"/>
  <polygon points="12,6.2 14.9,9.1 12,12.0 9.1,9.1" fill="#FBBC05"/>
  <polygon points="12,12.0 18.6,9.1 15.7,12.0 12,15.7" fill="#EA4335" fill-opacity="0.86"/>
</svg>
''';

const String _dashboardXAiSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <g stroke="#6E6E73" stroke-width="2.2" stroke-linecap="round">
    <path d="M4 5l16 14"/>
    <path d="M20 5L4 19"/>
  </g>
</svg>
''';

const String _dashboardDeepSeekSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <g fill="none" stroke="#4D6BFE" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
    <path d="M4.3 12.2c0-3.8 3.2-6.8 7.1-6.8 1.3 0 2.5.3 3.6.9-.3.5-.5 1.1-.5 1.8 0 1.7 1.3 3 3 3 .8 0 1.5-.3 2-.8.3.6.4 1.3.4 2 0 3.8-3.1 6.8-7.1 6.8-3.9 0-7.1-3-7.1-6.8Z"/>
    <circle cx="9.7" cy="11.3" r="0.9" fill="#4D6BFE" stroke="none"/>
    <path d="M6.8 13.8c1.2.9 2.7 1.4 4.3 1.4"/>
  </g>
</svg>
''';

const String _dashboardQwenSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <g fill="none" stroke="#5A58F8" stroke-width="1.9" stroke-linejoin="round">
    <path d="M12 3.2l2.4 4.1h4.7l2.3 4.1-2.3 4.1h-4.7L12 19.6l-2.4-4.1H4.9L2.6 11.4l2.3-4.1h4.7L12 3.2Z"/>
    <path d="M8.5 8.4h7l-3.5 6.2-3.5-6.2Z"/>
  </g>
</svg>
''';

const String _dashboardDefaultModelSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="7" fill="none" stroke="#6AA6D8" stroke-width="2"/>
  <circle cx="12" cy="12" r="2" fill="#6AA6D8"/>
</svg>
''';

(String, Color) _dashboardMonitorStatusView(_ModelMonitorStatus status) {
  switch (status) {
    case _ModelMonitorStatus.normal:
      return ('正常', const Color(0xFF49DBA1));
    case _ModelMonitorStatus.warning:
      return ('告警', const Color(0xFFF5B85A));
    case _ModelMonitorStatus.down:
      return ('不可用', const Color(0xFFF07E7E));
  }
}

Future<void> _runDashboardModelCheck(_HomePageState state, HomeThemeStyle theme) async {
  if (state._checkingModelHealth) {
    return;
  }
  state.setState(() {
    state._checkingModelHealth = true;
  });

  await Future<void>.delayed(const Duration(milliseconds: 900));

  final math.Random random = math.Random();
  final List<_ModelMonitorItem> updated = state._modelMonitorItems.map((_ModelMonitorItem item) {
    final int latency = (item.latencyMs + random.nextInt(280) - 80).clamp(160, 2600);
    _ModelMonitorStatus status;
    if (latency >= 1800 || random.nextDouble() < 0.06) {
      status = _ModelMonitorStatus.down;
    } else if (latency >= 1100 || random.nextDouble() < 0.24) {
      status = _ModelMonitorStatus.warning;
    } else {
      status = _ModelMonitorStatus.normal;
    }
    return item.copyWith(latencyMs: latency, status: status);
  }).toList(growable: false);

  if (!state.mounted) {
    return;
  }

  state.setState(() {
    state._modelMonitorItems = updated;
    state._dashboardUpdatedAt = DateTime.now();
    state._checkingModelHealth = false;
  });

  ScaffoldMessenger.of(state.context).showSnackBar(
    const SnackBar(content: Text('模型健康检查已完成')),
  );
}

