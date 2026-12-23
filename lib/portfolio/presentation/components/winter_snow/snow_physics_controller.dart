import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_surface_registry.dart';

/// One falling flake. Mutable on purpose: flakes are recycled, never reallocated.
class SnowFlake {
  double x = 0, y = 0, r = 1, vy = 40;
  double phase = 0, swayAmp = 10, swayFreq = 1;
  double alpha = 0.8;

  /// Near flakes (bigger, faster) are the only ones that land on UI surfaces;
  /// far flakes only reach the floor, which keeps the parallax believable.
  bool near = false;

  /// Decided once per fall, so a flake does not get a new chance every frame.
  bool landsOnSurfaces = false;
}

/// A height field of snow resting on a surface's top edge.
class SnowPile {
  SnowPile(double width, this.maxDepth) : _h = Float32List(_colsFor(width)) {
    _width = width;
  }

  static const double colW = 5;

  static int _colsFor(double w) => math.max(2, (w / colW).ceil());

  Float32List _h;
  double _width = 0;
  double maxDepth;

  /// Set every frame for the shed-on-move check.
  Rect? lastFullRect;

  int get cols => _h.length;
  double get width => _width;
  Float32List get heights => _h;

  bool get isEmpty {
    for (final v in _h) {
      if (v > 0.3) return false;
    }
    return true;
  }

  /// Stretches the existing height field to a new width.
  void resize(double width) {
    final n = _colsFor(width);
    _width = width;
    if (n == _h.length) return;
    final old = _h;
    final next = Float32List(n);
    for (var i = 0; i < n; i++) {
      final src = (i + 0.5) / n * old.length - 0.5;
      final a = src.floor().clamp(0, old.length - 1);
      final b = (a + 1).clamp(0, old.length - 1);
      final t = (src - a).clamp(0.0, 1.0);
      next[i] = old[a] * (1 - t) + old[b] * t;
    }
    _h = next;
  }

  /// Rounded caps: piles thin out toward both ends of the edge.
  double capAt(int i) {
    final taper = (cols * 0.16).clamp(1.5, 9.0);
    final d = math.min(i + 0.5, cols - i - 0.5) / taper;
    final t = d.clamp(0.0, 1.0);
    return maxDepth * (t * t * (3 - 2 * t));
  }

  double heightAt(double localX) {
    if (localX < 0 || localX > _width) return 0;
    final f = localX / colW - 0.5;
    final a = f.floor().clamp(0, cols - 1);
    final b = (a + 1).clamp(0, cols - 1);
    final t = (f - a).clamp(0.0, 1.0);
    return _h[a] * (1 - t) + _h[b] * t;
  }

  static const List<double> _kernel = [0.25, 0.6, 1, 0.6, 0.25];

  /// Drops a soft mound of [peak] pixels centered at [localX].
  void deposit(double localX, double peak) {
    final c = (localX / colW).floor();
    for (var k = 0; k < _kernel.length; k++) {
      final i = c + k - 2;
      if (i < 0 || i >= cols) continue;
      _h[i] = math.min(capAt(i), _h[i] + peak * _kernel[k]);
    }
  }

  /// Spreads [area] (px²) evenly over columns within [radius] of [localX].
  void depositArea(double localX, double area, double radius) {
    final c0 = ((localX - radius) / colW).floor().clamp(0, cols - 1);
    final c1 = ((localX + radius) / colW).ceil().clamp(0, cols - 1);
    final n = c1 - c0 + 1;
    final add = area / (n * colW);
    for (var i = c0; i <= c1; i++) {
      _h[i] = math.min(capAt(i), _h[i] + add);
    }
  }

  /// Removes up to [maxArea] px² of snow within [radius] of [localX] and
  /// returns how much was taken.
  double absorb(double localX, double radius, double maxArea) {
    final c0 = ((localX - radius) / colW).floor().clamp(0, cols - 1);
    final c1 = ((localX + radius) / colW).ceil().clamp(0, cols - 1);
    var available = 0.0;
    for (var i = c0; i <= c1; i++) {
      available += _h[i];
    }
    available *= colW;
    if (available <= 0.01) return 0;
    final take = math.min(available, maxArea);
    final keep = 1 - take / available;
    for (var i = c0; i <= c1; i++) {
      _h[i] *= keep;
    }
    return take;
  }

  /// Angle-of-repose pass: steep steps slump into their neighbours.
  void relax() {
    const limit = 1.5;
    for (var i = 0; i < cols - 1; i++) {
      final d = _h[i] - _h[i + 1];
      if (d > limit) {
        final t = (d - limit) * 0.25;
        _h[i] -= t;
        _h[i + 1] = math.min(capAt(i + 1), _h[i + 1] + t);
      } else if (d < -limit) {
        final t = (-d - limit) * 0.25;
        _h[i + 1] -= t;
        _h[i] = math.min(capAt(i), _h[i] + t);
      }
    }
  }

  void prefill(math.Random rng, double fraction) {
    for (var i = 0; i < cols; i++) {
      _h[i] = capAt(i) * (fraction + (rng.nextDouble() - 0.5) * 0.12);
    }
  }

  void clear() => _h.fillRange(0, _h.length, 0);
}

class Snowball {
  Snowball(this.pos, this.r);

  Offset pos;
  Offset vel = Offset.zero;
  double r;
  double spin = 0;

  /// Pointer id holding the ball, or null when free.
  int? pointer;
  Offset grabOffset = Offset.zero;

  /// Surface id the ball sits on, or null when airborne.
  String? restingOn;
  double restTime = 0;

  bool get isHeld => pointer != null;
  double get area => math.pi * r * r;
}

/// A short-lived splat / shed particle.
class SnowBit {
  double x = 0, y = 0, vx = 0, vy = 0, r = 1.5, life = 1, maxLife = 1;
}

/// A pile ready to paint: the pile plus where its edge is this frame.
class SnowPileView {
  SnowPileView(this.pile, this.rect);
  final SnowPile pile;
  final Rect rect;
}

class _Grab {
  _Grab(this.ball, PointerDeviceKind kind)
    : tracker = VelocityTracker.withKind(kind);
  final Snowball ball;
  final VelocityTracker tracker;
  Offset lastPos = Offset.zero;
  double speed = 0;
}

/// Owns the whole snow scene: the on/off switch, the surface registry,
/// falling flakes, piles, snowballs and splats. One shared instance drives
/// both the navbar toggle and the overlay.
class SnowPhysicsController extends ChangeNotifier {
  SnowPhysicsController({SnowSurfaceRegistry? registry})
    : registry = registry ?? SnowSurface.defaultRegistry;

  static final SnowPhysicsController instance = SnowPhysicsController();

  final SnowSurfaceRegistry registry;

  /// Whether the visitor turned snow on. Off by default.
  final ValueNotifier<bool> enabled = ValueNotifier(false);

  static const String floorId = '__floor';
  static const int maxBalls = 6;
  static const int maxBits = 260;
  static const double maxBallRadius = 34;
  static const double minBallRadius = 7;
  static const double _gravity = 1500;
  static const double _packing = 0.6;

  final math.Random _rng = math.Random();

  final List<SnowFlake> flakes = [];
  final List<Snowball> balls = [];
  final List<SnowBit> bits = [];
  final Map<String, SnowPile> _piles = {};
  final Map<int, _Grab> _grabs = {};

  /// Piles visible this frame, rebuilt every tick for the painter.
  final List<SnowPileView> visiblePiles = [];

  List<SnowSurfaceSnapshot> _surfaces = const [];
  Size _size = Size.zero;
  double _time = 0;
  bool reducedMotion = false;
  bool _seeded = false;

  Size get size => _size;
  double get wind => reducedMotion
      ? 0
      : 16 * math.sin(_time * 0.13) + 7 * math.sin(_time * 0.47);

  bool get _isCompact => _size.width < 768;
  int get _maxFlakes => _isCompact ? 70 : 160;

  void toggle() => setEnabled(!enabled.value);

  void setEnabled(bool value) {
    if (enabled.value == value) return;
    enabled.value = value;
    if (!value) {
      flakes.clear();
      clearSnow();
      _seeded = false;
    }
    notifyListeners();
  }

  /// Clears piles, snowballs and splats ("مسح الثلج"). Falling snow keeps going.
  void clearSnow() {
    for (final p in _piles.values) {
      p.clear();
    }
    balls.clear();
    bits.clear();
    _grabs.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Simulation
  // ---------------------------------------------------------------------------

  void tick(double dt, RenderBox overlay) {
    if (!enabled.value || !overlay.hasSize) return;
    dt = dt.clamp(0.0, 1 / 30);
    _size = overlay.size;
    _time += dt;

    _surfaces = registry.resolve(overlay, _size);
    _syncPiles();

    if (!reducedMotion) {
      _updateFlakes(dt);
    } else if (flakes.isNotEmpty) {
      flakes.clear();
    }
    _updateHeld(dt);
    _updateBalls(dt);
    _updateBits(dt);
    for (final v in visiblePiles) {
      v.pile.relax();
    }
    notifyListeners();
  }

  SnowPile _pileFor(String id, double width, double maxDepth) {
    final pile = _piles.putIfAbsent(id, () {
      final p = SnowPile(width, maxDepth);
      if (reducedMotion) p.prefill(_rng, 0.55);
      return p;
    });
    pile.maxDepth = maxDepth;
    if ((pile.width - width).abs() > 0.5) pile.resize(width);
    return pile;
  }

  Rect get _floorRect =>
      Rect.fromLTRB(0, _size.height, _size.width, _size.height + 1);

  void _syncPiles() {
    visiblePiles.clear();
    for (final s in _surfaces) {
      if (!s.config.accumulates || s.rect.width < 6) continue;
      final pile = _pileFor(s.id, s.rect.width, s.config.maxDepth);
      final last = pile.lastFullRect;
      if (s.config.shedOnMove &&
          last != null &&
          (last.topLeft - s.fullRect.topLeft).distance > 1.5) {
        _shed(pile, s.rect);
      }
      pile.lastFullRect = s.fullRect;
      visiblePiles.add(SnowPileView(pile, s.rect));
    }
    final floor = _pileFor(floorId, _size.width, _isCompact ? 16 : 26);
    visiblePiles.add(SnowPileView(floor, _floorRect));
  }

  /// Turns a pile into falling bits (used when the mascot is dragged).
  void _shed(SnowPile pile, Rect rect) {
    final h = pile.heights;
    for (var i = 0; i < pile.cols; i += 2) {
      if (h[i] < 0.8 || bits.length >= maxBits) continue;
      _spawnBit(
        rect.left + (i + 0.5) * SnowPile.colW,
        rect.top - h[i] * 0.5,
        (_rng.nextDouble() - 0.5) * 120,
        -40 - _rng.nextDouble() * 80,
      );
    }
    pile.clear();
  }

  /// The y of the snow's top at overlay x [x] on pile [v].
  double _topAt(SnowPileView v, double x) =>
      v.rect.top - v.pile.heightAt(x - v.rect.left);

  // --- flakes ---------------------------------------------------------------

  void _resetFlake(SnowFlake f, {required bool anywhere}) {
    final depth = _rng.nextDouble();
    f.near = depth > 0.45;
    f.r = f.near ? 1.6 + depth * 1.8 : 0.8 + depth * 1.4;
    f.vy = 28 + depth * 62 + _rng.nextDouble() * 10;
    f.alpha = 0.35 + depth * 0.55;
    f.phase = _rng.nextDouble() * math.pi * 2;
    f.swayAmp = 6 + _rng.nextDouble() * 18;
    f.swayFreq = 0.6 + _rng.nextDouble() * 1.2;
    f.landsOnSurfaces = f.near && _rng.nextDouble() < 0.6;
    f.x = _rng.nextDouble() * (_size.width + 80) - 40;
    f.y = anywhere
        ? _rng.nextDouble() * _size.height
        : -10 - _rng.nextDouble() * 40;
  }

  void _updateFlakes(double dt) {
    final target = math.min(
      _maxFlakes,
      (_size.width * _size.height / (_isCompact ? 11000 : 8000)).round(),
    );
    while (flakes.length < target) {
      final f = SnowFlake();
      _resetFlake(f, anywhere: !_seeded);
      flakes.add(f);
    }
    if (flakes.length > target) flakes.length = target;
    _seeded = true;

    final w = wind;
    final floor = visiblePiles.last;
    for (final f in flakes) {
      f.phase += f.swayFreq * dt;
      final depthFactor = f.near ? 1.0 : 0.55;
      f.x += (w * depthFactor + math.sin(f.phase) * f.swayAmp) * dt;
      final step = f.vy * dt;
      f.y += step;

      if (f.x < -40) f.x += _size.width + 80;
      if (f.x > _size.width + 40) f.x -= _size.width + 80;

      if (f.landsOnSurfaces) {
        var landed = false;
        for (var i = 0; i < visiblePiles.length - 1; i++) {
          final v = visiblePiles[i];
          if (f.x < v.rect.left || f.x > v.rect.right) continue;
          final top = _topAt(v, f.x);
          if (f.y >= top && f.y <= top + step + 5) {
            v.pile.deposit(f.x - v.rect.left, f.r * 1.1);
            landed = true;
            break;
          }
        }
        if (landed) {
          _resetFlake(f, anywhere: false);
          continue;
        }
      }
      if (f.y >= _topAt(floor, f.x)) {
        if (f.x >= 0 && f.x <= _size.width) {
          floor.pile.deposit(f.x, f.r * (f.near ? 1.1 : 0.5));
        }
        _resetFlake(f, anywhere: false);
      }
    }
  }

  // --- snowballs ------------------------------------------------------------

  void _updateHeld(double dt) {
    for (final g in _grabs.values) {
      final b = g.ball;
      // Ease the grab offset to zero so the ball centres under the finger.
      b.grabOffset *= math.pow(0.002, dt).toDouble();
      final target = g.lastPos + b.grabOffset;
      final moved = target - b.pos;
      b.spin += moved.dx / math.max(b.r, 1);
      b.pos = target;
      _gather(b, (220 + g.speed * 1.4) * dt);
    }
  }

  /// Rolls a held ball through any pile it touches, growing it.
  void _gather(Snowball b, double maxArea) {
    if (b.r >= maxBallRadius) return;
    for (final v in visiblePiles) {
      final x = b.pos.dx;
      if (x < v.rect.left - b.r || x > v.rect.right + b.r) continue;
      final top = _topAt(v, x.clamp(v.rect.left, v.rect.right));
      final bottom = b.pos.dy + b.r;
      if (bottom < top - 3 || b.pos.dy > v.rect.top + b.r * 0.5) continue;
      final taken = v.pile.absorb(x - v.rect.left, b.r * 0.9, maxArea);
      if (taken > 0) _grow(b, taken);
    }
  }

  void _grow(Snowball b, double area) {
    b.r = math.min(
      maxBallRadius,
      math.sqrt(b.r * b.r + area * _packing / math.pi),
    );
  }

  void _updateBalls(double dt) {
    final drag = math.pow(0.55, dt).toDouble();
    final toRemove = <Snowball>[];

    for (final b in balls) {
      if (b.isHeld) continue;

      // Riding a surface: follow it as it scrolls, roll with friction.
      if (b.restingOn != null) {
        final v = _viewFor(b.restingOn!);
        if (v == null ||
            b.pos.dx < v.rect.left - b.r * 0.3 ||
            b.pos.dx > v.rect.right + b.r * 0.3) {
          b.restingOn = null;
          b.restTime = 0;
          if (b.pos.dy < -b.r) toRemove.add(b);
        } else {
          b.vel = Offset(b.vel.dx * math.pow(0.08, dt), 0);
          b.pos = Offset(
            (b.pos.dx + b.vel.dx * dt).clamp(b.r, _size.width - b.r),
            _topAt(v, b.pos.dx.clamp(v.rect.left, v.rect.right)) - b.r + 2,
          );
          b.spin += b.vel.dx * dt / b.r;
          b.restTime += dt;
          if (b.restTime > 4) {
            _mergeInto(b, v);
            toRemove.add(b);
          }
          continue;
        }
      }

      final prevBottom = b.pos.dy + b.r;
      b.vel = Offset(b.vel.dx * drag, b.vel.dy * drag + _gravity * dt);
      b.pos += b.vel * dt;
      b.spin += b.vel.dx * dt / b.r;
      final speed = b.vel.distance;

      // Walls and ceiling.
      if (b.pos.dx - b.r < 0 || b.pos.dx + b.r > _size.width) {
        if (speed > 1100) {
          _splat(b, Offset(b.pos.dx < b.r ? 1 : -1, 0), null);
          toRemove.add(b);
          continue;
        }
        b.pos = Offset(b.pos.dx.clamp(b.r, _size.width - b.r), b.pos.dy);
        b.vel = Offset(-b.vel.dx * 0.45, b.vel.dy);
      }
      if (b.pos.dy - b.r < 0 && b.vel.dy < 0) {
        b.pos = Offset(b.pos.dx, b.r);
        b.vel = Offset(b.vel.dx, -b.vel.dy * 0.4);
      }

      // Obstacles (the mascot): full circle-vs-rect bounce.
      var hitObstacle = false;
      for (final s in _surfaces) {
        if (!s.config.isObstacle) continue;
        final r = s.fullRect;
        final closest = Offset(
          b.pos.dx.clamp(r.left, r.right),
          b.pos.dy.clamp(r.top, r.bottom),
        );
        final delta = b.pos - closest;
        final dist = delta.distance;
        if (dist >= b.r) continue;
        final n = dist > 0.001 ? delta / dist : const Offset(0, -1);
        if (speed > 1300) {
          _splat(b, n, null);
          toRemove.add(b);
          hitObstacle = true;
          break;
        }
        b.pos = closest + n * (b.r + 0.5);
        final vn = b.vel.dx * n.dx + b.vel.dy * n.dy;
        if (vn < 0) b.vel -= n * (vn * 1.6);
      }
      if (hitObstacle) continue;

      // One-way landing on surfaces and the floor.
      if (b.vel.dy > 0) {
        for (final v in visiblePiles) {
          if (b.pos.dx < v.rect.left || b.pos.dx > v.rect.right) continue;
          final top = _topAt(v, b.pos.dx);
          final isFloor = identical(v, visiblePiles.last);
          final bottom = b.pos.dy + b.r;
          if (bottom < top || (!isFloor && prevBottom > top + 6)) continue;

          if (b.vel.dy > 820) {
            _splat(b, const Offset(0, -1), v);
            toRemove.add(b);
          } else if (b.vel.dy > 120) {
            b.pos = Offset(b.pos.dx, top - b.r);
            b.vel = Offset(b.vel.dx * 0.8, -b.vel.dy * 0.32);
          } else {
            b.pos = Offset(b.pos.dx, top - b.r + 2);
            b.vel = Offset(b.vel.dx, 0);
            b.restingOn = isFloor ? floorId : _idOf(v);
            b.restTime = 0;
          }
          break;
        }
      }

      if (b.pos.dy > _size.height + 200 || b.pos.dy < -400) toRemove.add(b);
    }
    balls.removeWhere(toRemove.contains);
  }

  SnowPileView? _viewFor(String id) {
    if (id == floorId) return visiblePiles.last;
    final pile = _piles[id];
    for (final v in visiblePiles) {
      if (identical(v.pile, pile)) return v;
    }
    return null;
  }

  String? _idOf(SnowPileView v) {
    for (final e in _piles.entries) {
      if (identical(e.value, v.pile)) return e.key;
    }
    return null;
  }

  void _mergeInto(Snowball b, SnowPileView v) {
    v.pile.depositArea(
      b.pos.dx - v.rect.left,
      b.area / _packing * 0.8,
      b.r * 1.4,
    );
  }

  void _splat(Snowball b, Offset normal, SnowPileView? into) {
    // Part of the ball re-merges into the pile it hit; the rest scatters.
    into?.pile.depositArea(
      b.pos.dx - into.rect.left,
      b.area / _packing * 0.45,
      b.r * 2.2,
    );
    final count = (b.r * 0.9).clamp(8, 26).round();
    final base = b.vel.distance;
    for (var i = 0; i < count && bits.length < maxBits; i++) {
      final spread = (_rng.nextDouble() - 0.5) * math.pi * 0.95;
      final a = math.atan2(normal.dy, normal.dx) + spread;
      final s = 80 + _rng.nextDouble() * (180 + base * 0.22);
      _spawnBit(
        b.pos.dx + normal.dx * -b.r * 0.6 + (_rng.nextDouble() - 0.5) * b.r,
        b.pos.dy + normal.dy * -b.r * 0.6 + (_rng.nextDouble() - 0.5) * b.r,
        math.cos(a) * s + b.vel.dx * 0.15,
        math.sin(a) * s,
        r: 1.2 + _rng.nextDouble() * (b.r * 0.12),
      );
    }
  }

  void _spawnBit(double x, double y, double vx, double vy, {double? r}) {
    final bit = SnowBit()
      ..x = x
      ..y = y
      ..vx = vx
      ..vy = vy
      ..r = r ?? 1.2 + _rng.nextDouble() * 1.6
      ..maxLife = 0.7 + _rng.nextDouble() * 0.6;
    bit.life = bit.maxLife;
    bits.add(bit);
  }

  void _updateBits(double dt) {
    if (bits.isEmpty) return;
    final drag = math.pow(0.4, dt).toDouble();
    bits.removeWhere((p) {
      p.life -= dt;
      if (p.life <= 0) return true;
      final prevY = p.y;
      p.vx *= drag;
      p.vy = p.vy * drag + _gravity * 0.8 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.vy <= 0) return false;
      for (final v in visiblePiles) {
        if (p.x < v.rect.left || p.x > v.rect.right) continue;
        final top = _topAt(v, p.x);
        if (p.y >= top && prevY <= top + 4) {
          v.pile.deposit(p.x - v.rect.left, p.r * 0.35);
          return true;
        }
      }
      return false;
    });
  }

  // ---------------------------------------------------------------------------
  // Pointer interaction
  // ---------------------------------------------------------------------------

  Snowball? _ballAt(Offset p) {
    for (var i = balls.length - 1; i >= 0; i--) {
      final b = balls[i];
      if ((b.pos - p).distance <= b.r + 8) return b;
    }
    return null;
  }

  SnowPileView? _pileAt(Offset p) {
    for (final v in visiblePiles) {
      if (p.dx < v.rect.left || p.dx > v.rect.right) continue;
      final h = v.pile.heightAt(p.dx - v.rect.left);
      if (h < 2.5) continue;
      if (p.dy >= v.rect.top - h - 6 && p.dy <= v.rect.top + 3) return v;
    }
    return null;
  }

  /// True when [p] is on a snowball or on visible snow. The overlay only
  /// claims pointers here, so every other click reaches the page below.
  bool hitTest(Offset p) {
    if (!enabled.value) return false;
    return _ballAt(p) != null || _pileAt(p) != null;
  }

  void pointerDown(PointerDownEvent e) {
    if (!enabled.value) return;
    final p = e.localPosition;
    var ball = _ballAt(p);
    if (ball == null || ball.isHeld) {
      final v = _pileAt(p);
      if (v == null) return;
      final taken = v.pile.absorb(p.dx - v.rect.left, 14, 700);
      if (taken < 25) return;
      ball = Snowball(p, minBallRadius);
      _grow(ball, taken);
      _makeRoom();
      balls.add(ball);
    }
    ball
      ..pointer = e.pointer
      ..grabOffset = ball.pos - p
      ..restingOn = null
      ..restTime = 0
      ..vel = Offset.zero;
    final g = _Grab(ball, e.kind)..lastPos = p;
    g.tracker.addPosition(e.timeStamp, p);
    _grabs[e.pointer] = g;
    notifyListeners();
  }

  void pointerMove(PointerMoveEvent e) {
    final g = _grabs[e.pointer];
    if (g == null) return;
    g.tracker.addPosition(e.timeStamp, e.localPosition);
    g.lastPos = e.localPosition;
    g.speed = g.tracker.getVelocity().pixelsPerSecond.distance;
  }

  void pointerUp(PointerUpEvent e) {
    final g = _grabs.remove(e.pointer);
    if (g == null) return;
    g.tracker.addPosition(e.timeStamp, e.localPosition);
    var v = g.tracker.getVelocity().pixelsPerSecond;
    if (v.distance > 3000) v = v / v.distance * 3000;
    g.ball
      ..pointer = null
      ..grabOffset = Offset.zero
      ..vel = v;
  }

  void pointerCancel(PointerCancelEvent e) {
    final g = _grabs.remove(e.pointer);
    g?.ball.pointer = null;
  }

  /// Keeps at most [maxBalls]: the oldest free ball splats to make room.
  void _makeRoom() {
    if (balls.length < maxBalls) return;
    final oldest = balls.firstWhere(
      (b) => !b.isHeld,
      orElse: () => balls.first,
    );
    _splat(oldest, const Offset(0, -1), null);
    balls.remove(oldest);
    _grabs.removeWhere((_, g) => identical(g.ball, oldest));
  }
}
