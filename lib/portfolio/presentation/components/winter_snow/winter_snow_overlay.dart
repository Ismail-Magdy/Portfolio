import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_physics_controller.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/winter_season_helper.dart';

/// Full-screen snow layer. Place it in the root [Stack] above the page and
/// below the mascot:
///
/// ```dart
/// Stack(children: [
///   ?child,
///   const Positioned.fill(child: WinterSnowOverlay()),
///   const InteractivePixelMascot(...),
/// ])
/// ```
///
/// Renders nothing outside winter or while the toggle is off. While on, it
/// only takes pointers that land on snow or a snowball; everything else
/// passes through to the page.
class WinterSnowOverlay extends StatefulWidget {
  const WinterSnowOverlay({super.key, this.controller});

  /// Defaults to [SnowPhysicsController.instance].
  final SnowPhysicsController? controller;

  @override
  State<WinterSnowOverlay> createState() => _WinterSnowOverlayState();
}

class _WinterSnowOverlayState extends State<WinterSnowOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final GlobalKey _boxKey = GlobalKey(debugLabel: 'WinterSnowOverlay');
  Duration? _last;

  SnowPhysicsController get _c =>
      widget.controller ?? SnowPhysicsController.instance;

  @override
  void initState() {
    super.initState();
    _c.enabled.addListener(_syncTicker);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant WinterSnowOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.controller ?? SnowPhysicsController.instance;
    if (old != _c) {
      old.enabled.removeListener(_syncTicker);
      _c.enabled.addListener(_syncTicker);
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _c.enabled.removeListener(_syncTicker);
    _ticker.dispose();
    super.dispose();
  }

  void _syncTicker() {
    final run = _c.enabled.value && WinterSeasonHelper.isWinterNow();
    if (run && !_ticker.isActive) {
      _last = null;
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _last;
    _last = elapsed;
    if (prev == null) return;
    final box = _boxKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    _c.tick((elapsed - prev).inMicroseconds / 1e6, box);
  }

  @override
  Widget build(BuildContext context) {
    if (!WinterSeasonHelper.isWinterNow()) return const SizedBox.shrink();
    _c.reducedMotion = MediaQuery.disableAnimationsOf(context);

    return ValueListenableBuilder<bool>(
      valueListenable: _c.enabled,
      builder: (context, on, _) {
        if (!on) return const SizedBox.shrink();
        return _SnowHitGate(
          key: _boxKey,
          test: _c.hitTest,
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _c.pointerDown,
              onPointerMove: _c.pointerMove,
              onPointerUp: _c.pointerUp,
              onPointerCancel: _c.pointerCancel,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _SnowPainter(_c),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Lets a pointer through unless [test] says it is on snow.
class _SnowHitGate extends SingleChildRenderObjectWidget {
  const _SnowHitGate({super.key, required this.test, super.child});

  final bool Function(Offset position) test;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSnowHitGate(test);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderSnowHitGate renderObject,
  ) {
    renderObject.test = test;
  }
}

class _RenderSnowHitGate extends RenderProxyBox {
  _RenderSnowHitGate(this.test);

  bool Function(Offset position) test;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position) || !test(position)) return false;
    return super.hitTest(result, position: position);
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.c) : super(repaint: c);

  final SnowPhysicsController c;

  static const Color _snow = Color(0xFFF7FBFF);
  static const Color _snowShade = Color(0xFFD5E6F5);
  static const Color _snowEdge = Color(0x5582A9CC);

  // Flakes are batched into three size buckets: three draw calls a frame.
  static final List<Float32List> _buckets = List.generate(
    3,
    (_) => Float32List(400),
  );
  static const List<double> _bucketWidth = [2.0, 3.6, 5.4];
  static const List<double> _bucketAlpha = [0.45, 0.7, 0.92];

  @override
  void paint(Canvas canvas, Size size) {
    _paintFlakes(canvas);
    for (final v in c.visiblePiles) {
      _paintPile(canvas, v);
    }
    _paintBits(canvas);
    for (final b in c.balls) {
      _paintBall(canvas, b);
    }
  }

  void _paintFlakes(Canvas canvas) {
    final counts = [0, 0, 0];
    for (final f in c.flakes) {
      final k = f.r < 1.4 ? 0 : (f.r < 2.4 ? 1 : 2);
      final n = counts[k];
      if (n + 2 > _buckets[k].length) continue;
      _buckets[k][n] = f.x;
      _buckets[k][n + 1] = f.y;
      counts[k] = n + 2;
    }
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    for (var k = 0; k < 3; k++) {
      if (counts[k] == 0) continue;
      paint
        ..strokeWidth = _bucketWidth[k]
        ..color = _snow.withValues(alpha: _bucketAlpha[k]);
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.sublistView(_buckets[k], 0, counts[k]),
        paint,
      );
    }
  }

  void _paintPile(Canvas canvas, SnowPileView v) {
    final pile = v.pile;
    if (pile.isEmpty) return;
    final h = pile.heights;
    final n = pile.cols;
    final left = v.rect.left;
    final right = v.rect.right;
    final top = v.rect.top;
    const w = SnowPile.colW;

    double px(int i) => math.min(right, left + (i + 0.5) * w);

    final path = Path()
      ..moveTo(left, top + 1)
      ..lineTo(left, top - h[0] * 0.4);
    var prevX = px(0), prevY = top - h[0];
    path.lineTo(prevX, prevY);
    for (var i = 1; i < n; i++) {
      final x = px(i), y = top - h[i];
      path.quadraticBezierTo(prevX, prevY, (prevX + x) / 2, (prevY + y) / 2);
      prevX = x;
      prevY = y;
    }
    path
      ..lineTo(prevX, prevY)
      ..lineTo(right, top - h[n - 1] * 0.4)
      ..lineTo(right, top + 1)
      ..close();

    final depth = math.max(pile.maxDepth, 4.0);
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, top - depth),
        Offset(0, top + 1),
        const [_snow, _snow, _snowShade],
        const [0, 0.55, 1],
      );
    canvas.drawPath(path, paint);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = _snowEdge,
    );
  }

  void _paintBits(Canvas canvas) {
    if (c.bits.isEmpty) return;
    final paint = Paint();
    for (final p in c.bits) {
      final a = (p.life / p.maxLife).clamp(0.0, 1.0);
      paint.color = _snow.withValues(alpha: 0.35 + 0.6 * a);
      canvas.drawCircle(Offset(p.x, p.y), p.r, paint);
    }
  }

  void _paintBall(Canvas canvas, Snowball b) {
    final r = b.isHeld ? b.r * 1.05 : b.r;
    if (b.isHeld) {
      canvas.drawCircle(b.pos, r + 4, Paint()..color = const Color(0x3300ADB5));
    }
    // Contact shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: b.pos + Offset(0, r * 0.92),
        width: r * 1.5,
        height: r * 0.32,
      ),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawCircle(
      b.pos,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          b.pos + Offset(-r * 0.35, -r * 0.4),
          r * 1.45,
          const [Color(0xFFFFFFFF), Color(0xFFE8F1FA), Color(0xFFB4C9DE)],
          const [0, 0.55, 1],
        ),
    );
    // A few specks that turn with the roll, so motion reads as rolling.
    final speck = Paint()..color = const Color(0x6690AECB);
    for (var k = 0; k < 3; k++) {
      final a = b.spin + k * 2.1;
      canvas.drawCircle(
        b.pos + Offset(math.cos(a), math.sin(a)) * (r * 0.52),
        math.max(1.0, r * 0.07),
        speck,
      );
    }
    canvas.drawCircle(
      b.pos,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _snowEdge,
    );
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => oldDelegate.c != c;
}
