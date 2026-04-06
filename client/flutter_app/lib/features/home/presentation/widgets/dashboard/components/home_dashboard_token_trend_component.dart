part of '../../../../home_page.dart';

Widget _buildDashboardTokenUsageTrendPanel(
    _HomePageState state, HomeThemeStyle theme) {
  final List<_TokenUsageSeries> series = _buildDashboardTokenUsageSeriesByModel(
      state, state._tokenUsageGranularity);
  final List<_TokenUsagePoint> firstPoints =
      series.isEmpty ? const <_TokenUsagePoint>[] : series.first.points;
  final int latest = series.fold<int>(
    0,
    (int sum, _TokenUsageSeries item) =>
        sum + (item.points.isEmpty ? 0 : item.points.last.tokens),
  );
  final Iterable<int> allValues =
      series.expand((item) => item.points.map((p) => p.tokens));
  final int peak = allValues.isEmpty
      ? 0
      : allValues
          .reduce((int current, int next) => current > next ? current : next);
  final int avg = allValues.isEmpty
      ? 0
      : (allValues.fold<int>(0, (int sum, int value) => sum + value) /
              allValues.length)
          .round();
  final String startLabel = firstPoints.isEmpty
      ? '--'
      : _dashboardFormatTokenAxisLabel(
          firstPoints.first.time, state._tokenUsageGranularity);
  final String endLabel = firstPoints.isEmpty
      ? '--'
      : _dashboardFormatTokenAxisLabel(
          firstPoints.last.time, state._tokenUsageGranularity);
  final List<_ChartAxisTick> xTicks =
      _buildDashboardXAxisTicks(firstPoints, state._tokenUsageGranularity);

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: theme.panelColor,
      border: Border.all(color: theme.panelEdge),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Token 使用趋势',
                style: TextStyle(
                  color: theme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: _TokenUsageGranularity.values
                  .map(
                    (_TokenUsageGranularity granularity) =>
                        _buildDashboardTokenGranularityChip(
                            state, theme, granularity),
                  )
                  .toList(growable: false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: <Widget>[
            _dashboardMetricBadge(theme, '最新', state._compactNum(latest)),
            _dashboardMetricBadge(theme, '峰值', state._compactNum(peak)),
            _dashboardMetricBadge(theme, '平均', state._compactNum(avg)),
          ],
        ),
        const SizedBox(height: 12),
        if (series.isEmpty)
          Container(
            width: double.infinity,
            height: 280,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.popupBg,
              border: Border.all(color: theme.panelEdge.withValues(alpha: 0.7)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '暂无 Token 日志数据',
              style: TextStyle(
                color: theme.textSub,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            height: 280,
            child: CustomPaint(
              painter: _TokenUsageLineChartPainter(
                series: series,
                gridColor: theme.panelEdge.withValues(alpha: 0.8),
                textColor: theme.textSub,
                xTicks: xTicks,
              ),
            ),
          ),
        const SizedBox(height: 10),
        _buildDashboardModelLineLegend(theme, series),
        const SizedBox(height: 2),
        Text(
          '$startLabel  -  $endLabel',
          style: TextStyle(color: theme.textSub, fontSize: 11),
        ),
      ],
    ),
  );
}

List<_ChartAxisTick> _buildDashboardXAxisTicks(
  List<_TokenUsagePoint> points,
  _TokenUsageGranularity granularity,
) {
  if (points.isEmpty) {
    return const <_ChartAxisTick>[];
  }
  const List<double> anchors = <double>[0, 0.25, 0.5, 0.75, 1];
  return anchors.map((double position) {
    final int index = (position * (points.length - 1)).round();
    final DateTime time = points[index.clamp(0, points.length - 1)].time;
    return _ChartAxisTick(
      position: position,
      label: _dashboardFormatTokenAxisLabel(time, granularity),
    );
  }).toList(growable: false);
}

Widget _buildDashboardModelLineLegend(
  HomeThemeStyle theme,
  List<_TokenUsageSeries> series,
) {
  return Wrap(
    spacing: 12,
    runSpacing: 8,
    children: series.map((_TokenUsageSeries item) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: item.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            item.model,
            style: TextStyle(
              color: theme.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }).toList(growable: false),
  );
}

Widget _buildDashboardTokenGranularityChip(
  _HomePageState state,
  HomeThemeStyle theme,
  _TokenUsageGranularity granularity,
) {
  final bool selected = state._tokenUsageGranularity == granularity;
  return InkWell(
    borderRadius: BorderRadius.circular(999),
    onTap: () {
      if (state._tokenUsageGranularity == granularity) {
        return;
      }
      state.setState(() {
        state._tokenUsageGranularity = granularity;
      });
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: selected
            ? theme.accentColor.withValues(alpha: 0.16)
            : theme.popupBg,
        border: Border.all(
          color: selected ? theme.accentColor : theme.panelEdge,
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _dashboardTokenGranularityLabel(granularity),
        style: TextStyle(
          color: selected ? theme.accentColor : theme.textSub,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    ),
  );
}

Widget _dashboardMetricBadge(HomeThemeStyle theme, String label, String value) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: theme.popupBg,
      border: Border.all(color: theme.panelEdge),
      borderRadius: BorderRadius.circular(8),
    ),
    child: RichText(
      text: TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: '$label: ',
            style: TextStyle(color: theme.textSub, fontSize: 12),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              color: theme.textMain,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

List<_TokenUsageSeries> _buildDashboardTokenUsageSeriesByModel(
  _HomePageState state,
  _TokenUsageGranularity granularity,
) {
  if (state._dashboardTokenLogs.isEmpty) {
    return const <_TokenUsageSeries>[];
  }

  final DateTime now = DateTime.now();
  const List<Color> palette = <Color>[
    Color(0xFF4C9AFF),
    Color(0xFF37D39A),
    Color(0xFFF6C14E),
    Color(0xFFEA5A8E),
    Color(0xFF8E7DF2),
    Color(0xFF3DD5E7),
    Color(0xFFFF8C42),
    Color(0xFFA4B2C7),
  ];
  late final int count;
  late final Duration step;
  late final int topModelLimit;

  switch (granularity) {
    case _TokenUsageGranularity.day:
      count = 15;
      step = const Duration(days: 1);
      topModelLimit = 8;
      break;
    case _TokenUsageGranularity.hour:
      count = 24;
      step = const Duration(hours: 1);
      topModelLimit = 8;
      break;
    case _TokenUsageGranularity.minute:
      count = 60;
      step = const Duration(minutes: 1);
      topModelLimit = 6;
      break;
  }

  final DateTime windowEnd = _truncateDashboardTime(now, granularity);
  final DateTime windowStart = windowEnd.subtract(step * (count - 1));
  final DateTime filterEndExclusive = windowEnd.add(step);

  final List<_DashboardTokenLogEntry> entries = state._dashboardTokenLogs
      .where(
        (_DashboardTokenLogEntry item) =>
            !item.timestamp.isBefore(windowStart) &&
            item.timestamp.isBefore(filterEndExclusive),
      )
      .toList(growable: false);
  if (entries.isEmpty) {
    return const <_TokenUsageSeries>[];
  }

  final Map<String, int> totalsByKey = <String, int>{};
  for (final _DashboardTokenLogEntry entry in entries) {
    final String key = _dashboardTokenSeriesKey(entry);
    totalsByKey[key] = (totalsByKey[key] ?? 0) + math.max(0, entry.totalTokens);
  }

  // 这里需要使用可变 List，因为后面会按展示上限裁剪尾部模型；
  // 如果保留 fixed-length List，removeRange 会在页面启动时直接抛异常。
  final List<String> selectedKeys = totalsByKey.keys.toList()
    ..sort(
      (String a, String b) => (totalsByKey[b] ?? 0).compareTo(
        totalsByKey[a] ?? 0,
      ),
    );
  if (selectedKeys.length > topModelLimit) {
    selectedKeys.removeRange(topModelLimit, selectedKeys.length);
  }

  final int stepMs = step.inMilliseconds;
  return List<_TokenUsageSeries>.generate(selectedKeys.length,
      (int seriesIndex) {
    final String key = selectedKeys[seriesIndex];
    final List<int> buckets = List<int>.filled(count, 0);
    for (final _DashboardTokenLogEntry entry in entries) {
      if (_dashboardTokenSeriesKey(entry) != key) continue;
      final int deltaMs =
          entry.timestamp.difference(windowStart).inMilliseconds;
      final int index = deltaMs ~/ stepMs;
      if (index < 0 || index >= count) continue;
      buckets[index] += math.max(0, entry.totalTokens);
    }

    final List<_TokenUsagePoint> points = List<_TokenUsagePoint>.generate(
      count,
      (int i) => _TokenUsagePoint(
        time: windowStart.add(step * i),
        tokens: buckets[i],
      ),
    );

    return _TokenUsageSeries(
      model: _dashboardTokenSeriesLabel(key),
      color: palette[seriesIndex % palette.length],
      points: points,
    );
  });
}

DateTime _truncateDashboardTime(
  DateTime value,
  _TokenUsageGranularity granularity,
) {
  switch (granularity) {
    case _TokenUsageGranularity.day:
      return DateTime(value.year, value.month, value.day);
    case _TokenUsageGranularity.hour:
      return DateTime(value.year, value.month, value.day, value.hour);
    case _TokenUsageGranularity.minute:
      return DateTime(
        value.year,
        value.month,
        value.day,
        value.hour,
        value.minute,
      );
  }
}

String _dashboardTokenSeriesKey(_DashboardTokenLogEntry entry) {
  final String provider =
      entry.provider.trim().isEmpty ? 'unknown' : entry.provider.trim();
  final String model =
      entry.model.trim().isEmpty ? '(default)' : entry.model.trim();
  return '$provider::$model';
}

String _dashboardTokenSeriesLabel(String key) {
  final List<String> parts = key.split('::');
  if (parts.length != 2) return key;
  final String provider = parts[0];
  final String model = parts[1];
  if (model == '(default)') return provider;
  return '$provider/$model';
}

String _dashboardTokenGranularityLabel(_TokenUsageGranularity granularity) {
  switch (granularity) {
    case _TokenUsageGranularity.day:
      return '天';
    case _TokenUsageGranularity.hour:
      return '小时';
    case _TokenUsageGranularity.minute:
      return '分钟';
  }
}

String _dashboardFormatTokenAxisLabel(
  DateTime value,
  _TokenUsageGranularity granularity,
) {
  switch (granularity) {
    case _TokenUsageGranularity.day:
      return '${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    case _TokenUsageGranularity.hour:
      return '${value.hour.toString().padLeft(2, '0')}:00';
    case _TokenUsageGranularity.minute:
      return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }
}

class _TokenUsageLineChartPainter extends CustomPainter {
  const _TokenUsageLineChartPainter({
    required this.series,
    required this.gridColor,
    required this.textColor,
    required this.xTicks,
    this.points = const <_TokenUsagePoint>[],
    this.lineColor = const Color(0x00000000),
    this.fillColor = const Color(0x00000000),
  });

  final List<_TokenUsageSeries> series;
  final Color gridColor;
  final Color textColor;
  final List<_ChartAxisTick> xTicks;
  final List<_TokenUsagePoint> points;
  final Color lineColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 56;
    const double rightPad = 8;
    const double topPad = 8;
    const double bottomPad = 28;
    final Rect chartRect = Rect.fromLTWH(
      leftPad,
      topPad,
      size.width - leftPad - rightPad,
      size.height - topPad - bottomPad,
    );
    final Paint gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final double y = chartRect.top + chartRect.height * i / 4;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
    }

    if (series.isEmpty || series.every((item) => item.points.isEmpty)) {
      return;
    }

    final List<int> allValues = series
        .expand((item) => item.points.map((p) => p.tokens))
        .toList(growable: false);
    final int minValue = allValues
        .reduce((int current, int next) => current < next ? current : next);
    final int maxValue = allValues
        .reduce((int current, int next) => current > next ? current : next);
    final int range = math.max(1, maxValue - minValue);
    final TextPainter yTextPainter =
        TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i <= 4; i++) {
      final double ratio = (4 - i) / 4;
      final int value = (minValue + range * ratio).round();
      final double y = chartRect.top + chartRect.height * i / 4;
      yTextPainter.text = TextSpan(
        text: _formatTokenValue(value),
        style: TextStyle(color: textColor, fontSize: 10),
      );
      yTextPainter.layout(maxWidth: leftPad - 8);
      yTextPainter.paint(
        canvas,
        Offset(leftPad - yTextPainter.width - 8, y - yTextPainter.height / 2),
      );
    }

    final TextPainter xTextPainter =
        TextPainter(textDirection: TextDirection.ltr);
    for (final _ChartAxisTick tick in xTicks) {
      final double x = chartRect.left + chartRect.width * tick.position;
      canvas.drawLine(
        Offset(x, chartRect.top),
        Offset(x, chartRect.bottom),
        gridPaint..color = gridColor.withValues(alpha: 0.6),
      );
      xTextPainter.text = TextSpan(
        text: tick.label,
        style: TextStyle(color: textColor, fontSize: 10),
      );
      xTextPainter.layout();
      final double labelX = (x - xTextPainter.width / 2)
          .clamp(0, size.width - xTextPainter.width);
      xTextPainter.paint(canvas, Offset(labelX, chartRect.bottom + 6));
    }

    Offset pointAt(List<_TokenUsagePoint> points, int index) {
      final double x = points.length == 1
          ? chartRect.left
          : chartRect.left + chartRect.width * index / (points.length - 1);
      final double yRatio = (points[index].tokens - minValue) / range;
      final double y = chartRect.bottom - yRatio * chartRect.height;
      return Offset(x, y);
    }

    for (final _TokenUsageSeries line in series) {
      if (line.points.isEmpty) {
        continue;
      }
      final List<Offset> offsets = List<Offset>.generate(
        line.points.length,
        (int i) => pointAt(line.points, i),
      );
      final Path linePath = Path();
      final Offset first = offsets.first;
      linePath.moveTo(first.dx, first.dy);
      if (offsets.length == 1) {
        linePath.lineTo(first.dx, first.dy);
      } else {
        for (int i = 1; i < offsets.length - 1; i++) {
          final Offset current = offsets[i];
          final Offset next = offsets[i + 1];
          final Offset mid = Offset(
            (current.dx + next.dx) / 2,
            (current.dy + next.dy) / 2,
          );
          linePath.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
        }
        final Offset penultimate = offsets[offsets.length - 2];
        final Offset last = offsets.last;
        linePath.quadraticBezierTo(
            penultimate.dx, penultimate.dy, last.dx, last.dy);
      }

      final Paint linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = line.color;
      canvas.drawPath(linePath, linePaint);

      final Offset last = offsets.last;
      final Paint dotPaint = Paint()..color = line.color;
      canvas.drawCircle(last, 2.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TokenUsageLineChartPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.textColor != textColor ||
        oldDelegate.xTicks != xTicks;
  }
}

String _formatTokenValue(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  return value.toString();
}
