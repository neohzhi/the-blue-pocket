import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';

/// One-line text that scrolls when it is wider than its slot.
///
/// Follows the user's font size (measured and drawn with the same
/// [TextScaler]) and does not scroll when the user asked for reduced motion:
/// in that case the whole message is shown, wrapped, instead.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;

  const MarqueeText({super.key, required this.text, required this.style});

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const double _pixelsPerSecond = 28.0;
  static const double _gap = 48.0;
  static const Duration _startDelay = Duration(seconds: 1);

  Timer? _startTimer;
  double? _activeScrollDistance;
  int _startGeneration = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final reduce = prefersReducedMotion(context);
    if (reduce == _reduceMotion) return;

    _reduceMotion = reduce;
    if (reduce) _rest();
  }

  @override
  void didUpdateWidget(covariant MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.text != oldWidget.text || widget.style != oldWidget.style) {
      _rest();
    }
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _rest() {
    ++_startGeneration;
    _startTimer?.cancel();
    _startTimer = null;
    _activeScrollDistance = null;
    _controller.stop();
    _controller.value = 0;
  }

  /// [_rest] for use from build, where the controller must not be touched
  /// synchronously.
  void _restAfterFrame() {
    ++_startGeneration;
    final hadTimer = _startTimer != null;
    _startTimer?.cancel();
    _startTimer = null;
    _activeScrollDistance = null;
    if (!hadTimer && !_controller.isAnimating) return;

    final gen = _startGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && gen == _startGeneration) _rest();
    });
  }

  void _startIfNeeded(double scrollDistance) {
    if (_reduceMotion) return;

    final distanceChanged =
        _activeScrollDistance != null &&
        (scrollDistance - _activeScrollDistance!).abs() > 1.0;

    if (distanceChanged) {
      final gen = ++_startGeneration;
      _startTimer?.cancel();
      _startTimer = null;
      _activeScrollDistance = scrollDistance;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _reduceMotion || gen != _startGeneration) return;
        _controller.stop();
        _controller.value = 0;
        _scheduleStart(scrollDistance);
      });
      return;
    }

    if (_controller.isAnimating || (_startTimer?.isActive ?? false)) {
      return;
    }

    _activeScrollDistance = scrollDistance;
    _scheduleStart(scrollDistance);
  }

  void _scheduleStart(double scrollDistance) {
    _startTimer?.cancel();
    final ms = (scrollDistance / _pixelsPerSecond * 1000).round();
    _controller.duration = Duration(milliseconds: ms);

    // One cancellable timer, so rebuilds during the delay don't queue more
    // starts and a disposed bar leaves nothing pending.
    _startTimer = Timer(_startDelay, () {
      _startTimer = null;
      if (mounted && !_reduceMotion && !_controller.isAnimating) {
        _controller.repeat();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Reduced motion: no scrolling, and no truncation either; the full message
    // wraps onto as many lines as it needs.
    if (_reduceMotion) {
      _restAfterFrame();
      return Text(widget.text, style: widget.style);
    }

    final scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final textWidth = measureTextWidth(
          context,
          widget.text,
          widget.style,
          scaler: scaler,
        );

        if (textWidth <= constraints.maxWidth) {
          _restAfterFrame();
          return Text(widget.text, style: widget.style);
        }

        final lineHeight = measureLineHeight(
          context,
          widget.style,
          text: widget.text,
          scaler: scaler,
        );
        final scrollDistance = textWidth + _gap;
        _startIfNeeded(scrollDistance);

        final line = Text(
          widget.text,
          style: widget.style,
          maxLines: 1,
          softWrap: false,
          textScaler: scaler,
        );
        final strip = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            line,
            const SizedBox(width: _gap),
            line,
          ],
        );

        return Semantics(
          label: widget.text,
          child: ExcludeSemantics(
            child: ClipRect(
              child: SizedBox(
                height: lineHeight,
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  minWidth: 0,
                  maxWidth: double.infinity,
                  child: AnimatedBuilder(
                    animation: _controller,
                    child: strip,
                    builder: (context, child) {
                      final dx = -(_controller.value * scrollDistance);
                      return Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
