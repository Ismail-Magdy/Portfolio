import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:ismailmagdy/portfolio/presentation/components/mascot/pixel_mascot_painter.dart';
import 'package:ismailmagdy/portfolio/presentation/components/mascot/retro_speech_bubble.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_surface_registry.dart';

/// Emotional states for the 8-bit pixel mascot
enum MascotMood { idle, mischievous, excited, angry, shy, dizzy }

/// A persistent, draggable, physics-enabled 8-bit pixel-art mascot overlay
/// designed for Flutter Web portfolios.
///
/// Place directly inside a root [Stack] covering your entire app/page.
class InteractivePixelMascot extends StatefulWidget {
  const InteractivePixelMascot({
    super.key,
    this.size = 76.0,
    this.initialAlignment = const Alignment(0.92, 0.85),
    this.primaryColor = const Color(0xFF6366F1),
    this.accentColor = const Color(0xFF22D3EE),
    this.customQuotes,
    this.autoQuipInterval = const Duration(seconds: 16),
  });

  /// Rendered width and height of the square 16x16 pixel grid.
  final double size;

  /// Starting position relative to the viewport when first mounted.
  final Alignment initialAlignment;

  /// Main body color of the pixel character.
  final Color primaryColor;

  /// Accent color used for horns/ears and highlights.
  final Color accentColor;

  /// Optional list of custom sassy remarks. Falls back to built-in dev quips.
  final List<String>? customQuotes;

  /// How often the mascot spontaneously pops a remark while idle.
  /// Set to [Duration.zero] to disable automatic quips.
  final Duration autoQuipInterval;

  @override
  State<InteractivePixelMascot> createState() => _InteractivePixelMascotState();
}

class _InteractivePixelMascotState extends State<InteractivePixelMascot>
    with TickerProviderStateMixin {
  static const List<String> _defaultQuotes = [
    'بتبص على إيه يا معلم، ناوي تطلب شغلانة ولا إيه؟',
    'منور يا باشا، الشغل النظيف بيحكي عن نفسه',
    'بتفرج ببلاش ولا معاك قرشين للمصلحة؟',
    'اقعد اقعد، اشرب قهوتك وتفرج براحتك',
    'هو إنت جاي تقيمني ولا تتفرج على الجمال؟',
    'الحتة دي مخدومة تكتكة.. أقصد شغالة تمام التمام',
    'يا سيدي اذكر الله، السيت أب ده متكلف',
    'هات الشغلانة دي وأنا أطلعها لك على الفرازة',
    'إيدك عن الماوس، بلاش لعب في السيرفرات',
  ];

  static const List<String> _dragQuotes = [
    'يا عم سيب الماوس، اتدغدغت',
    'رايح فين بيا يا هندسة؟',
    "خط أحمر يا باشا, سيبني لحالي ولا أقولك... هات الحلاوة الأول عشان أسكت"
        'وييييييي',
  ];

  static const List<String> _angryQuotes = [
    'بس بقى, هشتكي للبوليس والله!',
    'يا عم ارحمني، هو أنا لعبة في إيدك؟',
    'تاني؟! طب والله ما أنا متحرك من مكاني',
  ];

  static const List<String> _excitedQuotes = [
    'أيوة كده.. سيب إيدك بقى وخلينا حبايب',
    'الله ينور',
  ];

  late final AnimationController _idleController;
  late final AnimationController _bounceController;
  late final AnimationController _shakeController;
  late final Ticker _physicsTicker;

  final math.Random _rng = math.Random();

  Offset _position = Offset.zero;
  Offset _velocity = Offset.zero;
  Size _viewportSize = Size.zero;
  EdgeInsets _safePadding = EdgeInsets.zero;
  bool _hasInitializedPosition = false;

  bool _isDragging = false;
  bool _isHovered = false;
  bool _isBlinking = false;
  double _dragTilt = 0.0;
  int _rapidTapCount = 0;

  MascotMood _mood = MascotMood.idle;
  String? _activeSpeech;
  bool _speechVisible = false;

  Timer? _blinkTimer;
  Timer? _blinkCloseTimer;
  Timer? _speechTimer;
  Timer? _autoQuipTimer;
  Timer? _moodResetTimer;
  Timer? _tapComboTimer;
  Duration? _lastTickElapsed;

  List<String> get _quotes =>
      (widget.customQuotes != null && widget.customQuotes!.isNotEmpty)
      ? widget.customQuotes!
      : _defaultQuotes;

  @override
  void initState() {
    super.initState();

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _physicsTicker = createTicker(_onPhysicsTick);

    _scheduleNextBlink();
    _scheduleAutoQuip();
  }

  @override
  void dispose() {
    _idleController.dispose();
    _bounceController.dispose();
    _shakeController.dispose();
    _physicsTicker.dispose();
    _blinkTimer?.cancel();
    _blinkCloseTimer?.cancel();
    _speechTimer?.cancel();
    _autoQuipTimer?.cancel();
    _moodResetTimer?.cancel();
    _tapComboTimer?.cancel();
    super.dispose();
  }

  void _scheduleNextBlink() {
    _blinkTimer?.cancel();
    final delayMs = 2200 + _rng.nextInt(3200);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      if (_mood != MascotMood.dizzy && _mood != MascotMood.angry) {
        setState(() => _isBlinking = true);
        _blinkCloseTimer?.cancel();
        _blinkCloseTimer = Timer(const Duration(milliseconds: 130), () {
          if (!mounted) return;
          setState(() => _isBlinking = false);
          _scheduleNextBlink();
        });
      } else {
        _scheduleNextBlink();
      }
    });
  }

  void _scheduleAutoQuip() {
    _autoQuipTimer?.cancel();
    if (widget.autoQuipInterval <= Duration.zero) return;

    _autoQuipTimer = Timer.periodic(widget.autoQuipInterval, (_) {
      if (!mounted || _isDragging || _speechVisible) return;
      _setMood(MascotMood.mischievous, duration: const Duration(seconds: 4));
      _showSpeech(_quotes[_rng.nextInt(_quotes.length)]);
    });
  }

  void _setMood(
    MascotMood mood, {
    Duration duration = const Duration(seconds: 3),
  }) {
    _moodResetTimer?.cancel();
    setState(() => _mood = mood);
    if (mood != MascotMood.idle) {
      _moodResetTimer = Timer(duration, () {
        if (!mounted || _isDragging) return;
        setState(() {
          _mood = _isHovered ? .shy : .idle;
        });
      });
    }
  }

  void _showSpeech(
    String text, {
    Duration duration = const Duration(seconds: 4),
  }) {
    _speechTimer?.cancel();
    setState(() {
      _activeSpeech = text;
      _speechVisible = true;
    });
    _speechTimer = Timer(duration, () {
      if (!mounted) return;
      setState(() => _speechVisible = false);
    });
  }

  Rect _boundsFor(Size viewport, EdgeInsets padding) {
    const margin = 12.0;
    final minX = padding.left + margin;
    final minY = padding.top + margin;
    final maxX = math.max(
      minX,
      viewport.width - padding.right - widget.size - margin,
    );
    final maxY = math.max(
      minY,
      viewport.height - padding.bottom - widget.size - margin,
    );
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  Offset _clampPosition(Offset pos, Size viewport, EdgeInsets padding) {
    final bounds = _boundsFor(viewport, padding);
    return Offset(
      pos.dx.clamp(bounds.left, bounds.right),
      pos.dy.clamp(bounds.top, bounds.bottom),
    );
  }

  void _onPhysicsTick(Duration elapsed) {
    final prev = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (prev == null || _isDragging) return;

    final dt = ((elapsed - prev).inMicroseconds / 1e6).clamp(0.0, 0.05);
    if (dt <= 0) return;

    final bounds = _boundsFor(_viewportSize, _safePadding);
    var nextPos = _position + _velocity * dt;
    var vx = _velocity.dx;
    var vy = _velocity.dy;
    var bounced = false;

    const restitution = 0.58;
    if (nextPos.dx < bounds.left) {
      nextPos = Offset(bounds.left, nextPos.dy);
      vx = vx.abs() * restitution;
      bounced = true;
    } else if (nextPos.dx > bounds.right) {
      nextPos = Offset(bounds.right, nextPos.dy);
      vx = -vx.abs() * restitution;
      bounced = true;
    }

    if (nextPos.dy < bounds.top) {
      nextPos = Offset(nextPos.dx, bounds.top);
      vy = vy.abs() * restitution;
      bounced = true;
    } else if (nextPos.dy > bounds.bottom) {
      nextPos = Offset(nextPos.dx, bounds.bottom);
      vy = -vy.abs() * restitution;
      bounced = true;
    }

    final damping = math.pow(0.035, dt).toDouble();
    vx *= damping;
    vy *= damping;

    if (bounced) {
      _bounceController.forward(from: 0.0);
    }

    setState(() {
      _position = nextPos;
      _velocity = Offset(vx, vy);
      _dragTilt = (vx / 1400).clamp(-0.22, 0.22);
    });

    if (_velocity.distance < 12.0) {
      _physicsTicker.stop();
      _lastTickElapsed = null;
      setState(() {
        _velocity = Offset.zero;
        _dragTilt = 0.0;
      });
    }
  }

  void _handleTap() {
    _rapidTapCount++;
    _tapComboTimer?.cancel();
    _tapComboTimer = Timer(const Duration(milliseconds: 1200), () {
      _rapidTapCount = 0;
    });

    _bounceController.forward(from: 0.0);

    if (_rapidTapCount >= 4) {
      _shakeController.forward(from: 0.0);
      _setMood(MascotMood.angry, duration: const Duration(seconds: 3));
      _showSpeech(_angryQuotes[_rng.nextInt(_angryQuotes.length)]);
    } else if (_rapidTapCount == 2) {
      _setMood(MascotMood.excited, duration: const Duration(seconds: 3));
      _showSpeech(_excitedQuotes[_rng.nextInt(_excitedQuotes.length)]);
    } else {
      _setMood(MascotMood.mischievous, duration: const Duration(seconds: 3));
      _showSpeech(_quotes[_rng.nextInt(_quotes.length)]);
    }
  }

  void _handlePanStart(DragStartDetails details) {
    if (_physicsTicker.isActive) {
      _physicsTicker.stop();
      _lastTickElapsed = null;
    }
    setState(() {
      _isDragging = true;
      _velocity = Offset.zero;
    });
    _setMood(MascotMood.shy, duration: const Duration(seconds: 5));
    if (_rng.nextBool()) {
      _showSpeech(
        _dragQuotes[_rng.nextInt(_dragQuotes.length)],
        duration: const Duration(seconds: 2),
      );
    }
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    setState(() {
      _position = _clampPosition(
        _position + details.delta,
        _viewportSize,
        _safePadding,
      );
      _dragTilt = (details.delta.dx * 0.03).clamp(-0.26, 0.26);
    });
  }

  void _handlePanEnd(DragEndDetails details) {
    final speed = details.velocity.pixelsPerSecond.distance;
    setState(() {
      _isDragging = false;
      _dragTilt = 0.0;
    });

    _bounceController.forward(from: 0.0);

    if (speed > 260) {
      _velocity = details.velocity.pixelsPerSecond;
      _lastTickElapsed = null;
      _physicsTicker.start();
      _setMood(.dizzy, duration: const Duration(milliseconds: 2200));
      _showSpeech(
        speed > 950 ? 'Aaaah, My pixels' : 'Boing',
        duration: const Duration(seconds: 2),
      );
    } else {
      _setMood(.excited, duration: const Duration(seconds: 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    _safePadding = MediaQuery.paddingOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final newSize = Size(constraints.maxWidth, constraints.maxHeight);
        if (newSize.isEmpty) return const SizedBox.shrink();

        if (!_hasInitializedPosition) {
          _viewportSize = newSize;
          final bounds = _boundsFor(newSize, _safePadding);
          final aligned = widget.initialAlignment.alongSize(
            Size(bounds.width, bounds.height),
          );
          _position = Offset(bounds.left + aligned.dx, bounds.top + aligned.dy);
          _hasInitializedPosition = true;
        } else if (newSize != _viewportSize) {
          _viewportSize = newSize;
          _position = _clampPosition(_position, newSize, _safePadding);
        }

        final showBelow = _position.dy < _safePadding.top + 115;
        final alignRight = _position.dx > _viewportSize.width * 0.55;

        return Stack(
          clipBehavior: .none,
          children: [
            Positioned(
              left: _position.dx,
              top: _position.dy,
              // Snow can settle on the mascot's head, falls off when it is
              // dragged, and snowballs bounce off it
              child: SnowSurface(
                id: 'mascot',
                config: SnowSurfaceConfig(
                  horizontalInset: widget.size * 0.26,
                  topInset: widget.size * 0.1,
                  maxDepth: 6,
                  shedOnMove: true,
                  isObstacle: true,
                ),
                child: SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: Stack(
                    clipBehavior: .none,
                    children: [
                      if (_activeSpeech != null)
                        Positioned(
                          bottom: showBelow ? null : widget.size + 12,
                          top: showBelow ? widget.size + 12 : null,
                          right: alignRight ? 0 : null,
                          left: alignRight ? null : 0,
                          child: IgnorePointer(
                            ignoring: !_speechVisible,
                            child: AnimatedOpacity(
                              opacity: _speechVisible ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 180),
                              child: AnimatedScale(
                                scale: _speechVisible ? 1.0 : 0.85,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutBack,
                                alignment: showBelow
                                    ? (alignRight ? .topRight : .topLeft)
                                    : (alignRight ? .bottomRight : .bottomLeft),
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _speechVisible = false),
                                  child: RetroSpeechBubble(
                                    text: _activeSpeech!,
                                    accentColor: widget.accentColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      MouseRegion(
                        cursor: _isDragging
                            ? SystemMouseCursors.grabbing
                            : SystemMouseCursors.grab,
                        onEnter: (_) {
                          setState(() => _isHovered = true);
                          if (_mood == .idle) {
                            _setMood(
                              .mischievous,
                              duration: const Duration(seconds: 2),
                            );
                          }
                        },
                        onExit: (_) {
                          setState(() => _isHovered = false);
                        },
                        child: GestureDetector(
                          behavior: .opaque,
                          onTap: _handleTap,
                          onPanStart: _handlePanStart,
                          onPanUpdate: _handlePanUpdate,
                          onPanEnd: _handlePanEnd,
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _idleController,
                              _bounceController,
                              _shakeController,
                            ]),
                            builder: (context, child) {
                              final t = _idleController.value;
                              final bobY = _isDragging
                                  ? -6.0
                                  : math.sin(t * math.pi) * -5.0;

                              final b = _bounceController.value;
                              final squash = _bounceController.isAnimating
                                  ? math.sin(b * math.pi * 2) * (1.0 - b) * 0.22
                                  : 0.0;
                              final scaleX =
                                  (_isHovered && !_isDragging ? 1.06 : 1.0) +
                                  squash;
                              final scaleY =
                                  (_isHovered && !_isDragging ? 1.06 : 1.0) -
                                  squash;

                              final s = _shakeController.value;
                              final shakeX = _shakeController.isAnimating
                                  ? math.sin(s * math.pi * 6) * (1.0 - s) * 6.0
                                  : 0.0;

                              return Column(
                                mainAxisSize: .min,
                                children: [
                                  Expanded(
                                    child: Transform.translate(
                                      offset: Offset(shakeX, bobY),
                                      child: Transform.rotate(
                                        angle: _dragTilt,
                                        child: Transform.scale(
                                          scaleX: scaleX,
                                          scaleY: scaleY,
                                          alignment: .bottomCenter,
                                          child: RepaintBoundary(
                                            child: CustomPaint(
                                              size: Size.square(widget.size),
                                              painter: PixelMascotPainter(
                                                mood: _mood,
                                                isBlinking: _isBlinking,
                                                primaryColor:
                                                    widget.primaryColor,
                                                accentColor: widget.accentColor,
                                                pulsePhase: t,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Transform.scale(
                                    scaleX: _isDragging
                                        ? 0.55
                                        : 0.88 - (t * 0.14),
                                    scaleY: 1.0,
                                    child: Container(
                                      width: widget.size * 0.62,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: _isDragging ? 0.16 : 0.28,
                                        ),
                                        borderRadius: .circular(2),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
