import 'package:flutter/widgets.dart';

/// How a registered surface takes part in the snow simulation.
@immutable
class SnowSurfaceConfig {
  const SnowSurfaceConfig({
    this.horizontalInset = 0,
    this.topInset = 0,
    this.maxDepth = 9,
    this.accumulates = true,
    this.shedOnMove = false,
    this.isObstacle = false,
  });

  /// Pixels trimmed from each side of the top edge, so snow does not hang
  /// over rounded corners (a pill or circle needs a larger inset).
  final double horizontalInset;

  /// Pixels to move the resting edge down from the widget's top, for widgets
  /// whose visible shape starts below their bounds (the mascot's head).
  final double topInset;

  /// The deepest the snow cap on this surface can grow, in pixels.
  final double maxDepth;

  /// Whether flakes land and pile up on the top edge.
  final bool accumulates;

  /// Drops the pile as falling bits when the surface moves on its own
  /// (for example the draggable mascot). Scrolling does not count.
  final bool shedOnMove;

  /// Snowballs bounce off the whole rect, not only its top edge.
  final bool isObstacle;
}

/// A resolved surface for one simulation frame, in overlay coordinates.
class SnowSurfaceSnapshot {
  SnowSurfaceSnapshot(this.id, this.rect, this.fullRect, this.config);

  final String id;

  /// The top edge span snow can rest on (inset applied).
  final Rect rect;

  /// The unmodified bounds of the widget.
  final Rect fullRect;

  final SnowSurfaceConfig config;
}

class _SurfaceEntry {
  _SurfaceEntry(this.key, this.config);
  final GlobalKey key;
  SnowSurfaceConfig config;
  bool active = true;
}

/// Maps surface ids to the widgets they belong to, and resolves their current
/// on-screen rects on demand. Rects are read from render boxes every frame,
/// so scrolling, resizing and layout changes are picked up for free.
class SnowSurfaceRegistry {
  final Map<String, _SurfaceEntry> _entries = {};

  void register(String id, GlobalKey key, SnowSurfaceConfig config) {
    _entries[id] = _SurfaceEntry(key, config);
  }

  void update(String id, GlobalKey key, SnowSurfaceConfig config, bool active) {
    final entry = _entries[id];
    if (entry == null || entry.key != key) {
      register(id, key, config);
    }
    _entries[id]!
      ..config = config
      ..active = active;
  }

  void unregister(String id, GlobalKey key) {
    if (_entries[id]?.key == key) _entries.remove(id);
  }

  bool get isEmpty => _entries.isEmpty;

  /// Returns every active, laid-out surface that overlaps [viewport],
  /// converted into [overlay]'s coordinate space.
  List<SnowSurfaceSnapshot> resolve(RenderBox overlay, Size viewport) {
    final out = <SnowSurfaceSnapshot>[];
    if (!overlay.attached) return out;
    final bounds = Offset.zero & viewport;

    _entries.forEach((id, entry) {
      if (!entry.active) return;
      final ro = entry.key.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;

      final Rect full;
      try {
        final topLeft = overlay.globalToLocal(ro.localToGlobal(Offset.zero));
        final bottomRight = overlay.globalToLocal(
          ro.localToGlobal(ro.size.bottomRight(Offset.zero)),
        );
        full = Rect.fromPoints(topLeft, bottomRight);
      } catch (_) {
        return; // Not in the same render tree any more.
      }
      if (full.isEmpty || !full.overlaps(bounds.inflate(40))) return;

      final inset = entry.config.horizontalInset.clamp(0.0, full.width / 2.5);
      final top = Rect.fromLTRB(
        full.left + inset,
        full.top + entry.config.topInset.clamp(0.0, full.height),
        full.right - inset,
        full.bottom,
      );
      out.add(SnowSurfaceSnapshot(id, top, full, entry.config));
    });
    return out;
  }
}

/// Registers its child as a surface snow can land on.
///
/// ```dart
/// SnowSurface(
///   id: 'hero-photo',
///   config: const SnowSurfaceConfig(maxDepth: 14),
///   child: photo,
/// )
/// ```
/// The surface goes inactive on its own when its route is covered
/// (TickerMode off), so piles never float above a page that is not visible.
class SnowSurface extends StatefulWidget {
  const SnowSurface({
    super.key,
    required this.id,
    required this.child,
    this.config = const SnowSurfaceConfig(),
    this.registry,
  });

  final String id;
  final SnowSurfaceConfig config;
  final Widget child;

  /// Defaults to [SnowSurfaceRegistry] from the shared snow scene.
  final SnowSurfaceRegistry? registry;

  /// The registry used when [registry] is null. Set by the snow scene.
  static SnowSurfaceRegistry defaultRegistry = SnowSurfaceRegistry();

  @override
  State<SnowSurface> createState() => _SnowSurfaceState();
}

class _SnowSurfaceState extends State<SnowSurface> {
  final GlobalKey _key = GlobalKey(debugLabel: 'SnowSurface');

  SnowSurfaceRegistry get _registry =>
      widget.registry ?? SnowSurface.defaultRegistry;

  @override
  void didUpdateWidget(covariant SnowSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.registry != widget.registry) {
      (oldWidget.registry ?? SnowSurface.defaultRegistry).unregister(
        oldWidget.id,
        _key,
      );
    }
  }

  @override
  void dispose() {
    _registry.unregister(widget.id, _key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = TickerMode.valuesOf(context).enabled;
    _registry.update(widget.id, _key, widget.config, visible);
    return KeyedSubtree(key: _key, child: widget.child);
  }
}
