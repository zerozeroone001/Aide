part of '../../../home_page.dart';

enum _TokenUsageGranularity {
  day,
  hour,
  minute,
}

class _TokenUsagePoint {
  const _TokenUsagePoint({
    required this.time,
    required this.tokens,
  });

  final DateTime time;
  final int tokens;
}

class _TokenUsageSeries {
  const _TokenUsageSeries({
    required this.model,
    required this.color,
    required this.points,
  });

  final String model;
  final Color color;
  final List<_TokenUsagePoint> points;
}

class _ChartAxisTick {
  const _ChartAxisTick({
    required this.position,
    required this.label,
  });

  final double position;
  final String label;
}

class _SystemMonitorSnapshot {
  const _SystemMonitorSnapshot({
    required this.collectedAt,
    required this.platformLabel,
    required this.cpuCores,
    required this.processMemoryMb,
    required this.dataHomePath,
    required this.dataHomeFileCount,
    required this.dataHomeDirectoryCount,
    required this.dataHomeTotalBytes,
    required this.tokenLogLinesToday,
    required this.systemLogLinesToday,
    required this.sessionCount,
    required this.chatMessageCount,
    required this.assistantMessageCount,
    required this.activeStreamCount,
    required this.uptimeSeconds,
    required this.serviceStatus,
  });

  factory _SystemMonitorSnapshot.empty() {
    return _SystemMonitorSnapshot(
      collectedAt: DateTime.fromMillisecondsSinceEpoch(0),
      platformLabel: '',
      cpuCores: 0,
      processMemoryMb: 0,
      dataHomePath: '',
      dataHomeFileCount: 0,
      dataHomeDirectoryCount: 0,
      dataHomeTotalBytes: 0,
      tokenLogLinesToday: 0,
      systemLogLinesToday: 0,
      sessionCount: 0,
      chatMessageCount: 0,
      assistantMessageCount: 0,
      activeStreamCount: 0,
      uptimeSeconds: 0,
      serviceStatus: '',
    );
  }

  final DateTime collectedAt;
  final String platformLabel;
  final int cpuCores;
  final int processMemoryMb;
  final String dataHomePath;
  final int dataHomeFileCount;
  final int dataHomeDirectoryCount;
  final int dataHomeTotalBytes;
  final int tokenLogLinesToday;
  final int systemLogLinesToday;
  final int sessionCount;
  final int chatMessageCount;
  final int assistantMessageCount;
  final int activeStreamCount;
  final int uptimeSeconds;
  final String serviceStatus;
}

extension _HomeDashboardSection on _HomePageState {
  Widget _buildDashboard(HomeThemeStyle theme) {
    final DateTime now = DateTime.now();
    final String fullDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    const List<String> weekdays = <String>[
      '\u5468\u4e00',
      '\u5468\u4e8c',
      '\u5468\u4e09',
      '\u5468\u56db',
      '\u5468\u4e94',
      '\u5468\u516d',
      '\u5468\u65e5',
    ];
    final String weekday = weekdays[(now.weekday - 1).clamp(0, 6)];
    final String updatedLabel =
        '\u6700\u8fd1\u66f4\u65b0 ${_formatDashboardUpdatedAt(_dashboardUpdatedAt)}';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '\u6a21\u578b\u670d\u52a1\u8fd0\u884c\u603b\u89c8',
            style: TextStyle(
              color: theme.textMain,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            updatedLabel,
            style: TextStyle(color: theme.textSub),
          ),
          const SizedBox(height: 16),
          _buildTopInfoPanel(theme, fullDate, weekday),
          const SizedBox(height: 16),
          _buildStatsPanel(theme),
          const SizedBox(height: 16),
          _buildSystemMonitorPanel(theme),
          const SizedBox(height: 16),
          _buildDashboardModelMonitorPanel(this, theme),
        ],
      ),
    );
  }

  Widget _buildTopInfoPanel(
    HomeThemeStyle theme,
    String fullDate,
    String weekday,
  ) {
    final List<(String, String)> items = <(String, String)>[
      ('\u65e5\u671f', fullDate),
      ('\u661f\u671f', weekday),
      ('\u4f4d\u7f6e', '\u6ee8\u6c5f\u7814\u53d1\u4e2d\u5fc3'),
      ('\u7f51\u7edc', '\u4e13\u7ebf\u5df2\u8fde\u63a5'),
      ('\u6e29\u5ea6', '24\u00b0C'),
      ('\u6e7f\u5ea6', '63%'),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth < 900) {
            return Wrap(
              spacing: 16,
              runSpacing: 10,
              children: items
                  .map((item) => _infoInline(theme, item.$1, item.$2))
                  .toList(growable: false),
            );
          }

          return Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++) ...<Widget>[
                Expanded(child: _infoInline(theme, items[i].$1, items[i].$2)),
                if (i != items.length - 1)
                  Container(
                    width: 1,
                    height: 38,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: theme.panelEdge.withValues(alpha: 0.8),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _infoInline(HomeThemeStyle theme, String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: TextStyle(color: theme.textSub, fontSize: 12)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: theme.textMain,
            fontWeight: FontWeight.w700,
            fontSize: 24,
            height: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsPanel(HomeThemeStyle theme) {
    final _DashboardStatsSnapshot? stats = _dashboardStats;
    final int totalTokens = stats?.totalTokens ?? 0;
    final int totalRequests = stats?.totalRequests ?? 0;
    final int successRequests = stats?.successRequests ?? 0;
    final int failedRequests = stats?.failedRequests ?? 0;
    final double avgRpm = stats?.avgRpm ?? 0;
    final double avgTpm = stats?.avgTpm ?? 0;
    final double successRate = stats?.successRate ?? 0;
    final double requestChangePct = stats?.requestChangePct24h ?? 0;
    final double tokenChangePct = stats?.tokenChangePct24h ?? 0;

    final List<Widget> cards = <Widget>[
      _metricCard(
        theme,
        '\u603b Token',
        _compactNum(totalTokens),
        '\u8f93\u5165 ${_compactNum(stats?.inputTokens ?? 0)} | \u8f93\u51fa ${_compactNum(stats?.outputTokens ?? 0)}',
      ),
      _metricCard(
        theme,
        '\u603b\u8bf7\u6c42\u6570',
        _commaNum(totalRequests),
        '\u6210\u529f ${_commaNum(successRequests)} | \u5931\u8d25 ${_commaNum(failedRequests)}',
      ),
      _metricCard(
        theme,
        '\u5e73\u5747 RPM',
        avgRpm.toStringAsFixed(2),
        '24h \u8bf7\u6c42\u53d8\u5316 ${requestChangePct >= 0 ? '+' : ''}${requestChangePct.toStringAsFixed(1)}%',
      ),
      _metricCard(
        theme,
        '\u5e73\u5747 TPM',
        _compactNum(avgTpm.round()),
        '24h Token \u53d8\u5316 ${tokenChangePct >= 0 ? '+' : ''}${tokenChangePct.toStringAsFixed(1)}%',
      ),
      _metricCard(
        theme,
        '\u8bf7\u6c42\u6210\u529f\u7387',
        '${successRate.toStringAsFixed(2)}%',
        '\u5931\u8d25\u7387 ${(100 - successRate).toStringAsFixed(2)}%',
      ),
    ];

    if (_loadingDashboardStats) {
      cards.insert(
        0,
        SizedBox(
          width: double.infinity,
          child: Text(
            '\u7edf\u8ba1\u6570\u636e\u52a0\u8f7d\u4e2d...',
            style: TextStyle(color: theme.textSub),
          ),
        ),
      );
    }

    if (_dashboardStatsError.isNotEmpty) {
      cards.insert(
        0,
        SizedBox(
          width: double.infinity,
          child: Text(
            _dashboardStatsError,
            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: cards,
    );
  }

  Widget _metricCard(
    HomeThemeStyle theme,
    String title,
    String value,
    String subtitle,
  ) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: theme.textSub,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: theme.textMain,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: theme.textSub, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSystemMonitorPanel(HomeThemeStyle theme) {
    final _SystemMonitorSnapshot snapshot = _systemMonitor;
    final String updatedText = snapshot.collectedAt.millisecondsSinceEpoch <= 0
        ? '--'
        : _formatDashboardUpdatedAt(snapshot.collectedAt);

    final List<Widget> cards = <Widget>[
      _metricCard(
        theme,
        '进程内存',
        '${snapshot.processMemoryMb} MB',
        'CPU 核心 ${snapshot.cpuCores}',
      ),
      _metricCard(
        theme,
        '运行时长',
        _formatUptime(snapshot.uptimeSeconds),
        snapshot.platformLabel.isEmpty ? '--' : snapshot.platformLabel,
      ),
      _metricCard(
        theme,
        '会话与消息',
        '${snapshot.sessionCount} / ${snapshot.chatMessageCount}',
        '会话数 / 聊天消息数',
      ),
      _metricCard(
        theme,
        '助理消息',
        '${snapshot.assistantMessageCount}',
        '活动流 ${snapshot.activeStreamCount}',
      ),
      _metricCard(
        theme,
        'AIDE_HOME 文件',
        '${snapshot.dataHomeFileCount}',
        '目录 ${snapshot.dataHomeDirectoryCount}',
      ),
      _metricCard(
        theme,
        'AIDE_HOME 占用',
        _formatBytes(snapshot.dataHomeTotalBytes),
        snapshot.dataHomePath.trim().isEmpty ? '--' : snapshot.dataHomePath,
      ),
      _metricCard(
        theme,
        '今日 Token 日志',
        '${snapshot.tokenLogLinesToday}',
        'NDJSON 行数',
      ),
      _metricCard(
        theme,
        '今日系统日志',
        '${snapshot.systemLogLinesToday}',
        snapshot.serviceStatus.isEmpty
            ? '服务状态未知'
            : '服务状态: ${snapshot.serviceStatus}',
      ),
    ];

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
              Text(
                '系统监控',
                style: TextStyle(
                  color: theme.textMain,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '更新: $updatedText',
                style: TextStyle(color: theme.textSub, fontSize: 12),
              ),
              const Spacer(),
              IconButton(
                tooltip: '刷新系统监控',
                onPressed: _loadingSystemMonitor
                    ? null
                    : () {
                        _refreshSystemMonitorSnapshot();
                      },
                icon: _loadingSystemMonitor
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(theme.accentColor),
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: theme.textSub,
                      ),
              ),
            ],
          ),
          if (_systemMonitorError.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _systemMonitorError,
              style: const TextStyle(
                color: Color(0xFFE27783),
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: cards,
          ),
        ],
      ),
    );
  }

  String _formatDashboardUpdatedAt(DateTime time) {
    final String y = time.year.toString();
    final String m = time.month.toString().padLeft(2, '0');
    final String d = time.day.toString().padLeft(2, '0');
    final String h = time.hour.toString().padLeft(2, '0');
    final String min = time.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }

  String _compactNum(int value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(2)}B';
    }
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(2)}K';
    }
    return value.toString();
  }

  String _commaNum(int value) {
    final String raw = value.toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final int left = raw.length - i;
      buffer.write(raw[i]);
      if (left > 1 && left % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  String _formatUptime(int totalSeconds) {
    if (totalSeconds <= 0) return '0s';
    final int days = totalSeconds ~/ 86400;
    final int hours = (totalSeconds % 86400) ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;
    if (days > 0) return '${days}d ${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h ${minutes}m ${seconds}s';
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${seconds}s';
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const List<String> units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    double value = bytes.toDouble();
    int unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    final String text = value >= 100 || unitIndex == 0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$text ${units[unitIndex]}';
  }
}
