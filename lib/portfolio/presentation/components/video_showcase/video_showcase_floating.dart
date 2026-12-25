import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ismailmagdy/core/theme/app_colors.dart';
import 'package:video_player/video_player.dart';

/// Calm, minimalist floating action button anchored at the bottom-right corner
/// that lazy-loads and plays a showcase video inside a blurred modal.
///
/// The video asset is NOT initialized until the user taps the button, and is
/// fully disposed as soon as the modal closes.
class VideoShowcaseFloating extends StatefulWidget {
  const VideoShowcaseFloating({
    super.key,
    this.assetPath = 'assets/videos/showcase.mp4',
    this.navigatorKey,
    this.tooltip = 'Watch demo',
  });

  /// Asset path of the showcase video.
  final String assetPath;

  /// Optional [NavigatorState] key when placed above [Navigator]
  /// (e.g. inside `MaterialApp.builder`).
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Tooltip shown on desktop hover.
  final String tooltip;

  @override
  State<VideoShowcaseFloating> createState() => _VideoShowcaseFloatingState();
}

class _VideoShowcaseFloatingState extends State<VideoShowcaseFloating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _iconScale;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _iconScale = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _openVideoModal() {
    final targetContext = widget.navigatorKey?.currentContext ?? context;

    showGeneralDialog<void>(
      context: targetContext,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close video showcase',
      barrierColor: Colors.black.withValues(alpha: 0.6),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _VideoShowcaseDialog(assetPath: widget.assetPath);
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: curved,
          child: Stack(
            children: [
              // IgnorePointer lets showGeneralDialog's barrier handle outside taps.
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
              ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
                child: child,
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 768;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // On mobile, sit cleanly above the MobileBottomNavbar (height 64 + bottom 20).
    final rightOffset = isMobile ? 16.0 : 24.0;
    final bottomOffset = isMobile ? 96.0 : 24.0;

    return Positioned(
      right: rightOffset,
      bottom: bottomOffset,
      child: SafeArea(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Inline hover label (avoids needing an Overlay ancestor in MaterialApp.builder)
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _isHovered ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 180),
                child: AnimatedSlide(
                  offset: _isHovered ? Offset.zero : const Offset(0.15, 0),
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDark.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      widget.tooltip,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: GestureDetector(
                onTap: _openVideoModal,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: isMobile ? 48 : 52,
                  height: isMobile ? 48 : 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isHovered
                        ? const Color(0xFF13263B)
                        : AppColors.backgroundDark.withValues(alpha: 0.92),
                    border: Border.all(
                      color: _isHovered
                          ? AppColors.primary.withValues(alpha: 0.55)
                          : Colors.white.withValues(alpha: 0.14),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: reduceMotion
                        ? Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.textDark,
                            size: isMobile ? 24 : 26,
                          )
                        : ScaleTransition(
                            scale: _iconScale,
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: _isHovered
                                  ? AppColors.primaryRedesign
                                  : AppColors.textDark,
                              size: isMobile ? 24 : 26,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Blurred Video Modal (Lazy-loaded & Auto-disposed)
// =============================================================================

class _VideoShowcaseDialog extends StatefulWidget {
  const _VideoShowcaseDialog({required this.assetPath});

  final String assetPath;

  @override
  State<_VideoShowcaseDialog> createState() => _VideoShowcaseDialogState();
}

class _VideoShowcaseDialogState extends State<_VideoShowcaseDialog> {
  late final VideoPlayerController _controller;
  final FocusNode _focusNode = FocusNode();

  bool _isInitialized = false;
  bool _hasError = false;
  bool _isMuted = false;
  bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.asset(widget.assetPath);
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.play();
      if (!mounted) return;
      setState(() => _isInitialized = true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.pause();
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (!_isInitialized) return;
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  void _toggleMute() {
    if (!_isInitialized) return;
    final nextMuted = !_isMuted;
    _controller.setVolume(nextMuted ? 0.0 : 1.0);
    setState(() => _isMuted = nextMuted);
  }

  void _toggleFullscreen() {
    setState(() => _isFullscreen = !_isFullscreen);
  }

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final aspect = (_isInitialized && _controller.value.aspectRatio > 0)
        ? _controller.value.aspectRatio
        : 16 / 9;

    final maxModalWidth = _isFullscreen
        ? screenSize.width
        : math.min(920.0, screenSize.width * (isMobile ? 0.94 : 0.86));
    final maxModalHeight =
        _isFullscreen ? screenSize.height : screenSize.height * 0.84;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          if (_isFullscreen) {
            setState(() => _isFullscreen = false);
          } else {
            Navigator.of(context).pop();
          }
        }
      },
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: maxModalWidth,
            constraints: BoxConstraints(maxHeight: maxModalHeight),
            decoration: BoxDecoration(
              color: const Color(0xFF07111D),
              borderRadius: BorderRadius.circular(_isFullscreen ? 0 : 18),
              border: _isFullscreen
                  ? null
                  : Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 1.2,
                    ),
              boxShadow: _isFullscreen
                  ? const []
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 32,
                        offset: const Offset(0, 16),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_isFullscreen ? 0 : 17),
              child: Column(
                mainAxisSize:
                    _isFullscreen ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  // Video Viewport
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      color: Colors.black,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_hasError)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: Colors.white54,
                                    size: 36,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Unable to load showcase video.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (!_isInitialized)
                            AspectRatio(
                              aspectRatio: aspect,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _togglePlayPause,
                              child: Center(
                                child: AspectRatio(
                                  aspectRatio: aspect,
                                  child: VideoPlayer(_controller),
                                ),
                              ),
                            ),

                          // Top-right Close (X) Button
                          Positioned(
                            top: 12,
                            right: 12,
                            child: _OverlayIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Close (Esc)',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Controls Bar
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 10 : 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A1929),
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    child: ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: _controller,
                      builder: (context, value, _) {
                        final durationMs =
                            value.duration.inMilliseconds.toDouble();
                        final positionMs = value.position.inMilliseconds
                            .toDouble()
                            .clamp(0.0, durationMs > 0 ? durationMs : 0.0);

                        return Row(
                          children: [
                            // Play / Pause
                            _ControlIconButton(
                              icon: value.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              tooltip: value.isPlaying ? 'Pause' : 'Play',
                              onTap: _isInitialized ? _togglePlayPause : null,
                            ),
                            const SizedBox(width: 4),

                            // Mute / Unmute
                            _ControlIconButton(
                              icon: _isMuted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              tooltip: _isMuted ? 'Unmute' : 'Mute',
                              onTap: _isInitialized ? _toggleMute : null,
                            ),
                            const SizedBox(width: 8),

                            // Time Label
                            Text(
                              '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11.5,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Seek Slider
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 6,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 12,
                                  ),
                                  activeTrackColor: AppColors.primary,
                                  inactiveTrackColor:
                                      Colors.white.withValues(alpha: 0.16),
                                  thumbColor: AppColors.primaryRedesign,
                                  overlayColor:
                                      AppColors.primary.withValues(alpha: 0.2),
                                ),
                                child: Slider(
                                  value: durationMs > 0 ? positionMs : 0.0,
                                  min: 0.0,
                                  max: durationMs > 0 ? durationMs : 1.0,
                                  onChanged: _isInitialized && durationMs > 0
                                      ? (ms) {
                                          _controller.seekTo(
                                            Duration(milliseconds: ms.round()),
                                          );
                                        }
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),

                            // Fullscreen Toggle
                            _ControlIconButton(
                              icon: _isFullscreen
                                  ? Icons.close_fullscreen_rounded
                                  : Icons.open_in_full_rounded,
                              tooltip: _isFullscreen
                                  ? 'Exit fullscreen'
                                  : 'Fullscreen',
                              onTap: _toggleFullscreen,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.55),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
      ),
    );
  }
}

class _ControlIconButton extends StatelessWidget {
  const _ControlIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            color: onTap != null ? AppColors.textDark : Colors.white30,
            size: 20,
          ),
        ),
      ),
    );
  }
}
