part of '../../../../home_page.dart';

Widget _buildDashboardModelPieCard(
  _HomePageState state,
  HomeThemeStyle theme,
  String title,
  List<_ShareItem> items,
) {
  const List<Color> colors = <Color>[
    Color(0xFF4C9AFF),
    Color(0xFF37D39A),
    Color(0xFFF6C14E),
    Color(0xFFEA5A8E),
    Color(0xFF8E7DF2),
    Color(0xFF3DD5E7),
    Color(0xFFFF8C42),
    Color(0xFFA4B2C7),
  ];
  final int total = items.fold<int>(0, (int sum, _ShareItem e) => sum + e.requests);
  final List<_PieSlice> slices = <_PieSlice>[
    for (int i = 0; i < items.length; i++)
      _PieSlice(
        label: items[i].name,
        ratio: total == 0 ? 0 : items[i].requests / total,
        color: colors[i % colors.length],
      ),
  ];

  int? hitSliceIndex(Offset localPosition, double size) {
    final Offset center = Offset(size / 2, size / 2);
    final Offset delta = localPosition - center;
    final double distance = delta.distance;
    final double radius = size / 2;
    if (distance > radius) {
      return null;
    }

    final double angle = (math.atan2(delta.dy, delta.dx) + math.pi / 2) % (math.pi * 2);
    double start = 0;
    for (int i = 0; i < slices.length; i++) {
      final double sweep = slices[i].ratio * math.pi * 2;
      if (angle >= start && angle < start + sweep) {
        return i;
      }
      start += sweep;
    }
    return null;
  }

  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: theme.panelColor,
      border: Border.all(color: theme.panelEdge),
      borderRadius: BorderRadius.circular(10),
    ),
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < 760;
        final double pieSize = compact ? 240 : 320;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                color: theme.textMain,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildDashboardInteractivePieChart(state, theme, slices, pieSize, hitSliceIndex),
                      const SizedBox(height: 14),
                      _buildDashboardPieLegend(state, theme, slices),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildDashboardInteractivePieChart(state, theme, slices, pieSize, hitSliceIndex),
                      const SizedBox(width: 14),
                      Expanded(child: _buildDashboardPieLegend(state, theme, slices)),
                    ],
                  ),
          ],
        );
      },
    ),
  );
}

Widget _buildDashboardInteractivePieChart(
  _HomePageState state,
  HomeThemeStyle theme,
  List<_PieSlice> slices,
  double pieSize,
  int? Function(Offset localPosition, double size) hitSliceIndex,
) {
  return MouseRegion(
    onHover: (event) {
      final int? index = hitSliceIndex(event.localPosition, pieSize);
      if (state._hoveredPieSliceIndex != index) {
        state.setState(() => state._hoveredPieSliceIndex = index);
      }
    },
    onExit: (_) {
      if (state._hoveredPieSliceIndex != null) {
        state.setState(() => state._hoveredPieSliceIndex = null);
      }
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      width: pieSize,
      height: pieSize,
      child: CustomPaint(
        painter: _PieChartPainter(
          slices: slices,
          emptyColor: theme.frameColor,
          hoveredIndex: state._hoveredPieSliceIndex,
        ),
      ),
    ),
  );
}

Widget _buildDashboardPieLegend(
  _HomePageState state,
  HomeThemeStyle theme,
  List<_PieSlice> slices,
) {
  return Column(
    children: List<Widget>.generate(slices.length, (int i) {
      final _PieSlice slice = slices[i];
      final bool hovered = state._hoveredPieSliceIndex == i;
      return MouseRegion(
        onEnter: (_) {
          if (state._hoveredPieSliceIndex != i) {
            state.setState(() => state._hoveredPieSliceIndex = i);
          }
        },
        onExit: (_) {
          if (state._hoveredPieSliceIndex == i) {
            state.setState(() => state._hoveredPieSliceIndex = null);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: hovered ? slice.color.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          transform: hovered
              ? (Matrix4.identity()..translate(4.0, 0.0))
              : Matrix4.identity(),
          child: Row(
            children: <Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: slice.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  slice.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.textMain,
                    fontSize: 12,
                    fontWeight: hovered ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '${(slice.ratio * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  color: hovered ? theme.textMain : theme.textSub,
                  fontSize: 12,
                  fontWeight: hovered ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }),
  );
}
