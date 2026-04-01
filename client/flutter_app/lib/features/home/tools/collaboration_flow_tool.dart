import 'dart:math' as math;
import 'dart:ui' show PathMetric, Tangent;

import 'package:flutter/material.dart';

class FlowNodeItem {
  const FlowNodeItem({
    required this.id,
    required this.label,
    required this.avatar,
    this.isUser = false,
  });

  final String id;
  final String label;
  final String avatar;
  final bool isUser;
}

class FlowLinkItem {
  const FlowLinkItem({
    required this.fromId,
    required this.toId,
  });

  final String fromId;
  final String toId;

  FlowLinkItem copy() {
    return FlowLinkItem(fromId: fromId, toId: toId);
  }
}

class CollaborationFlowTool extends StatefulWidget {
  const CollaborationFlowTool({
    super.key,
    required this.nodes,
    required this.links,
    required this.positions,
    required this.onChanged,
    required this.panelColor,
    required this.borderColor,
    required this.textColor,
    required this.subTextColor,
    required this.accentColor,
  });

  final List<FlowNodeItem> nodes;
  final List<FlowLinkItem> links;
  final Map<String, Offset> positions;
  final void Function(List<FlowLinkItem> links, Map<String, Offset> positions)
  onChanged;
  final Color panelColor;
  final Color borderColor;
  final Color textColor;
  final Color subTextColor;
  final Color accentColor;

  @override
  State<CollaborationFlowTool> createState() => _CollaborationFlowToolState();
}

class _CollaborationFlowToolState extends State<CollaborationFlowTool>
    with SingleTickerProviderStateMixin {
  static const double _nodeWidth = 116;
  static const double _nodeHeight = 56;
  static const double _avatarRadius = 13;
  static const double _avatarCenterX = 8 + _avatarRadius;
  static const double _avatarCenterY = _nodeHeight / 2;

  late final AnimationController _flowController;
  late List<FlowLinkItem> _links;
  late Map<String, Offset> _positions;

  String? _dragFromNodeId;
  Offset? _dragPointerInCanvas;
  String? _hint;
  final GlobalKey _canvasKey = GlobalKey();
  DateTime? _lastPointerDownAt;
  Offset? _lastPointerDownPos;

  @override
  void initState() {
    super.initState();
    _flowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _links = widget.links.map((FlowLinkItem item) => item.copy()).toList();
    _positions = Map<String, Offset>.from(widget.positions);
    _ensureDefaults();
  }

  @override
  void didUpdateWidget(covariant CollaborationFlowTool oldWidget) {
    super.didUpdateWidget(oldWidget);
    final Set<String> nodeIds = widget.nodes.map((FlowNodeItem e) => e.id).toSet();
    _positions.removeWhere((String id, Offset _) => !nodeIds.contains(id));
    _links = _links
        .where(
          (FlowLinkItem l) => nodeIds.contains(l.fromId) && nodeIds.contains(l.toId),
        )
        .toList(growable: true);
    _ensureDefaults();
    _emitChange();
  }

  @override
  void dispose() {
    _flowController.dispose();
    super.dispose();
  }

  void _ensureDefaults() {
    final List<FlowNodeItem> agents = widget.nodes
        .where((FlowNodeItem n) => !n.isUser)
        .toList(growable: false);
    for (final FlowNodeItem node in widget.nodes) {
      if (_positions.containsKey(node.id)) continue;
      if (node.isUser) {
        _positions[node.id] = const Offset(0.44, 0.07);
      } else {
        final int idx = agents.indexWhere((FlowNodeItem n) => n.id == node.id);
        final int col = idx % 3;
        final int row = idx ~/ 3;
        _positions[node.id] = Offset(
          0.08 + 0.32 * col,
          0.28 + 0.24 * row,
        );
      }
    }
  }

  void _emitChange() {
    final List<FlowLinkItem> nextLinks = _links
        .map((FlowLinkItem e) => e.copy())
        .toList(growable: false);
    final Map<String, Offset> nextPositions = Map<String, Offset>.from(_positions);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onChanged(nextLinks, nextPositions);
    });
  }

  ({Offset from, Offset to}) _anchorPair(String fromId, String toId, Size size) {
    final Rect fromRect = _nodeRect(fromId, size);
    final Rect toRect = _nodeRect(toId, size);
    final Offset fromCenter = fromRect.center;
    final Offset toCenter = toRect.center;
    final double dx = toCenter.dx - fromCenter.dx;
    final double dy = toCenter.dy - fromCenter.dy;
    if (dx.abs() > dy.abs()) {
      if (dx >= 0) {
        return (
          from: Offset(fromRect.right, fromCenter.dy),
          to: Offset(toRect.left, toCenter.dy),
        );
      }
      return (
        from: Offset(fromRect.left, fromCenter.dy),
        to: Offset(toRect.right, toCenter.dy),
      );
    }
    if (dy >= 0) {
      return (
        from: Offset(fromCenter.dx, fromRect.bottom),
        to: Offset(toCenter.dx, toRect.top),
      );
    }
    return (
      from: Offset(fromCenter.dx, fromRect.top),
      to: Offset(toCenter.dx, toRect.bottom),
    );
  }

  Path _buildPath(Offset from, Offset to) {
    final double dx = to.dx - from.dx;
    final double dy = to.dy - from.dy;
    final Offset c1 = from + Offset(dx * 0.25, dy * 0.2);
    final Offset c2 = from + Offset(dx * 0.75, dy * 0.8);
    return Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, to.dx, to.dy);
  }

  int? _hitLinkIndex(Offset point, Size size) {
    const double threshold = 10;
    for (int i = _links.length - 1; i >= 0; i--) {
      final FlowLinkItem link = _links[i];
      final ({Offset from, Offset to}) p = _anchorPair(link.fromId, link.toId, size);
      final Path path = _buildPath(p.from, p.to);
      final PathMetric metric = path.computeMetrics().first;
      final int samples = math.max(24, (metric.length / 10).round());
      Offset? prev;
      for (int s = 0; s <= samples; s++) {
        final Tangent? t = metric.getTangentForOffset(metric.length * (s / samples));
        if (t == null) continue;
        final Offset curr = t.position;
        if (prev != null) {
          final double d = _distancePointToSegment(point, prev, curr);
          if (d <= threshold) return i;
        }
        prev = curr;
      }
    }
    return null;
  }

  double _distancePointToSegment(Offset p, Offset a, Offset b) {
    final Offset ab = b - a;
    final Offset ap = p - a;
    final double ab2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (ab2 == 0) return (p - a).distance;
    final double t = ((ap.dx * ab.dx + ap.dy * ab.dy) / ab2).clamp(0.0, 1.0);
    final Offset proj = a + ab * t;
    return (p - proj).distance;
  }

  bool _wouldCreateCycle(String fromId, String toId) {
    final Map<String, Set<String>> graph = <String, Set<String>>{};
    for (final FlowLinkItem link in _links) {
      graph.putIfAbsent(link.fromId, () => <String>{}).add(link.toId);
    }
    graph.putIfAbsent(fromId, () => <String>{}).add(toId);

    final Set<String> visiting = <String>{};
    final Set<String> visited = <String>{};

    bool dfs(String id) {
      if (visiting.contains(id)) return true;
      if (visited.contains(id)) return false;
      visiting.add(id);
      final Set<String> next = graph[id] ?? <String>{};
      for (final String n in next) {
        if (dfs(n)) return true;
      }
      visiting.remove(id);
      visited.add(id);
      return false;
    }

    final Set<String> keys = graph.keys.toSet();
    for (final String key in keys) {
      if (dfs(key)) return true;
    }
    return false;
  }

  Rect _nodeRect(String nodeId, Size canvasSize) {
    final Offset p = _positions[nodeId] ?? const Offset(0, 0);
    final double maxX = math.max(1, canvasSize.width - _nodeWidth);
    final double maxY = math.max(1, canvasSize.height - _nodeHeight);
    return Rect.fromLTWH(
      p.dx.clamp(0.0, 1.0) * maxX,
      p.dy.clamp(0.0, 1.0) * maxY,
      _nodeWidth,
      _nodeHeight,
    );
  }

  Offset _avatarCenter(String nodeId, Size canvasSize) {
    final Rect r = _nodeRect(nodeId, canvasSize);
    return Offset(r.left + _avatarCenterX, r.top + _avatarCenterY);
  }

  String? _hitAvatar(Offset canvasPoint, Size canvasSize) {
    for (final FlowNodeItem node in widget.nodes) {
      final Offset center = _avatarCenter(node.id, canvasSize);
      if ((canvasPoint - center).distance <= (_avatarRadius + 4)) {
        return node.id;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, String> names = <String, String>{
      for (final FlowNodeItem node in widget.nodes) node.id: node.label,
    };
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: widget.panelColor,
        border: Border.all(color: widget.borderColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '拖拽头像连线：从源 Agent 头像拖到目标 Agent 头像。仅允许无回流（有向无环）流程，双击连线可删除。',
            style: TextStyle(color: widget.subTextColor, fontSize: 12),
          ),
          if (_hint != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _hint!,
              style: TextStyle(color: widget.subTextColor, fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 380,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final Size canvasSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: widget.borderColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (PointerDownEvent event) {
                      final DateTime now = DateTime.now();
                      final DateTime? last = _lastPointerDownAt;
                      final Offset? lastPos = _lastPointerDownPos;
                      final bool isDoubleTap = last != null &&
                          now.difference(last).inMilliseconds <= 280 &&
                          lastPos != null &&
                          (event.localPosition - lastPos).distance <= 24;
                      _lastPointerDownAt = now;
                      _lastPointerDownPos = event.localPosition;
                      if (!isDoubleTap) return;
                      final int? hit = _hitLinkIndex(event.localPosition, canvasSize);
                      if (hit == null) return;
                      setState(() {
                        _links.removeAt(hit);
                        _hint = null;
                      });
                      _emitChange();
                    },
                    child: AnimatedBuilder(
                      animation: _flowController,
                      builder: (BuildContext context, Widget? child) {
                        return Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: Container(key: _canvasKey),
                            ),
                            for (final FlowNodeItem node in widget.nodes)
                              _buildNode(node, canvasSize),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _FlowLinkPainter(
                                    links: _links,
                                    positions: _positions,
                                    names: names,
                                    canvasSize: canvasSize,
                                    nodeSize: const Size(_nodeWidth, _nodeHeight),
                                    baseColor: widget.subTextColor.withValues(alpha: 0.7),
                                    accentColor: widget.accentColor,
                                    textColor: widget.subTextColor,
                                    phase: _flowController.value,
                                    previewFromId: _dragFromNodeId,
                                    previewToPoint: _dragPointerInCanvas,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNode(FlowNodeItem node, Size canvasSize) {
    final Rect rect = _nodeRect(node.id, canvasSize);
    final double maxX = math.max(1, canvasSize.width - _nodeWidth);
    final double maxY = math.max(1, canvasSize.height - _nodeHeight);

    return Positioned(
      left: rect.left,
      top: rect.top,
      child: GestureDetector(
        onPanUpdate: (DragUpdateDetails details) {
          setState(() {
            final Offset current = _positions[node.id] ?? const Offset(0, 0);
            final double nx = (current.dx * maxX + details.delta.dx) / maxX;
            final double ny = (current.dy * maxY + details.delta.dy) / maxY;
            _positions[node.id] = Offset(nx.clamp(0.0, 1.0), ny.clamp(0.0, 1.0));
          });
        },
        onPanEnd: (_) => _emitChange(),
        child: Container(
          width: _nodeWidth,
          height: _nodeHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: node.isUser
                ? widget.accentColor.withValues(alpha: 0.18)
                : widget.panelColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: node.isUser ? widget.accentColor : widget.borderColor,
            ),
          ),
          child: Row(
            children: <Widget>[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (DragStartDetails details) {
                  final RenderBox? box =
                      _canvasKey.currentContext?.findRenderObject() as RenderBox?;
                  if (box == null) return;
                  setState(() {
                    _dragFromNodeId = node.id;
                    _dragPointerInCanvas = box.globalToLocal(details.globalPosition);
                    _hint = null;
                  });
                },
                onPanUpdate: (DragUpdateDetails details) {
                  final RenderBox? box =
                      _canvasKey.currentContext?.findRenderObject() as RenderBox?;
                  if (box == null) return;
                  setState(() {
                    _dragPointerInCanvas = box.globalToLocal(details.globalPosition);
                  });
                },
                onPanEnd: (DragEndDetails details) {
                  if (_dragFromNodeId == null || _dragPointerInCanvas == null) {
                    setState(() {
                      _dragFromNodeId = null;
                      _dragPointerInCanvas = null;
                    });
                    return;
                  }
                  final String fromId = _dragFromNodeId!;
                  final String? toId = _hitAvatar(_dragPointerInCanvas!, canvasSize);
                  if (toId == null || toId == fromId) {
                    setState(() {
                      _dragFromNodeId = null;
                      _dragPointerInCanvas = null;
                    });
                    return;
                  }
                  final bool exists = _links.any(
                    (FlowLinkItem item) =>
                        item.fromId == fromId && item.toId == toId,
                  );
                  if (exists) {
                    setState(() {
                      _dragFromNodeId = null;
                      _dragPointerInCanvas = null;
                      _hint = '该连线已存在';
                    });
                    return;
                  }
                  if (_wouldCreateCycle(fromId, toId)) {
                    setState(() {
                      _dragFromNodeId = null;
                      _dragPointerInCanvas = null;
                      _hint = '不允许形成回路，请调整连线方向';
                    });
                    return;
                  }
                  setState(() {
                    _links.add(FlowLinkItem(fromId: fromId, toId: toId));
                    _dragFromNodeId = null;
                    _dragPointerInCanvas = null;
                    _hint = null;
                  });
                  _emitChange();
                },
                child: CircleAvatar(
                  radius: _avatarRadius,
                  backgroundColor: node.isUser
                      ? widget.accentColor
                      : widget.subTextColor.withValues(alpha: 0.72),
                  child: Text(
                    node.avatar,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  node.label,
                  style: TextStyle(
                    color: widget.textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowLinkPainter extends CustomPainter {
  const _FlowLinkPainter({
    required this.links,
    required this.positions,
    required this.names,
    required this.canvasSize,
    required this.nodeSize,
    required this.baseColor,
    required this.accentColor,
    required this.textColor,
    required this.phase,
    required this.previewFromId,
    required this.previewToPoint,
  });

  final List<FlowLinkItem> links;
  final Map<String, Offset> positions;
  final Map<String, String> names;
  final Size canvasSize;
  final Size nodeSize;
  final Color baseColor;
  final Color accentColor;
  final Color textColor;
  final double phase;
  final String? previewFromId;
  final Offset? previewToPoint;

  Rect _nodeRect(String nodeId) {
    final Offset p = positions[nodeId] ?? const Offset(0, 0);
    final double maxX = math.max(1, canvasSize.width - nodeSize.width);
    final double maxY = math.max(1, canvasSize.height - nodeSize.height);
    return Rect.fromLTWH(
      p.dx.clamp(0.0, 1.0) * maxX,
      p.dy.clamp(0.0, 1.0) * maxY,
      nodeSize.width,
      nodeSize.height,
    );
  }

  ({Offset from, Offset to}) _anchorPair(String fromId, String toId) {
    final Rect fromRect = _nodeRect(fromId);
    final Rect toRect = _nodeRect(toId);
    final Offset fromCenter = fromRect.center;
    final Offset toCenter = toRect.center;
    final double dx = toCenter.dx - fromCenter.dx;
    final double dy = toCenter.dy - fromCenter.dy;
    if (dx.abs() > dy.abs()) {
      if (dx >= 0) {
        return (
          from: Offset(fromRect.right, fromCenter.dy),
          to: Offset(toRect.left, toCenter.dy),
        );
      }
      return (
        from: Offset(fromRect.left, fromCenter.dy),
        to: Offset(toRect.right, toCenter.dy),
      );
    }
    if (dy >= 0) {
      return (
        from: Offset(fromCenter.dx, fromRect.bottom),
        to: Offset(toCenter.dx, toRect.top),
      );
    }
    return (
      from: Offset(fromCenter.dx, fromRect.top),
      to: Offset(toCenter.dx, toRect.bottom),
    );
  }

  Path _buildPath(Offset from, Offset to) {
    final double dx = to.dx - from.dx;
    final double dy = to.dy - from.dy;
    final Offset c1 = from + Offset(dx * 0.25, dy * 0.2);
    final Offset c2 = from + Offset(dx * 0.75, dy * 0.8);
    return Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, to.dx, to.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final Paint flowPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    for (final FlowLinkItem link in links) {
      final ({Offset from, Offset to}) p = _anchorPair(link.fromId, link.toId);
      final Path path = _buildPath(p.from, p.to);
      canvas.drawPath(path, linePaint);
      final PathMetric metric = path.computeMetrics().first;
      for (final double t in <double>[0.18, 0.46, 0.74]) {
        final double dist = ((t + phase) % 1.0) * metric.length;
        final Tangent? tangent = metric.getTangentForOffset(dist);
        if (tangent == null) continue;
        canvas.drawCircle(tangent.position, 2.6, flowPaint);
      }
      // Removed midpoint flow label per UI requirement.
    }

    if (previewFromId != null && previewToPoint != null) {
      final Rect fromRect = _nodeRect(previewFromId!);
      final Offset fromCenter = fromRect.center;
      final Offset to = previewToPoint!;
      final double dx = to.dx - fromCenter.dx;
      final double dy = to.dy - fromCenter.dy;
      Offset from;
      if (dx.abs() > dy.abs()) {
        from = dx >= 0
            ? Offset(fromRect.right, fromCenter.dy)
            : Offset(fromRect.left, fromCenter.dy);
      } else {
        from = dy >= 0
            ? Offset(fromCenter.dx, fromRect.bottom)
            : Offset(fromCenter.dx, fromRect.top);
      }
      final Path previewPath = _buildPath(from, to);
      final Paint previewPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawPath(previewPath, previewPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FlowLinkPainter oldDelegate) {
    return oldDelegate.links != links ||
        oldDelegate.positions != positions ||
        oldDelegate.phase != phase ||
        oldDelegate.previewFromId != previewFromId ||
        oldDelegate.previewToPoint != previewToPoint ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.accentColor != accentColor;
  }
}

