import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:vibration/vibration.dart';

class SliderButton extends StatefulWidget {
  ///To make button more customizable add your child widget
  final Widget? child;

  ///Sets the radius of corners of a button.
  final double radius;

  ///Use it to define a height and width of widget.
  final double height;
  final double width;
  final double buttonSize;

  ///Use it to define a color of widget.
  final Color backgroundColor;
  final Color baseColor;
  final Color highlightedColor;
  final Color buttonColor;

  ///Change it to gave a label on a widget of your choice.
  final Text? label;

  ///Gives a alignment to a slidder icon.
  final Alignment alignLabel;
  final BoxShadow boxShadow;
  final Widget icon;
  final Function action;

  ///Make it false if you want to deactivate the shimmer effect.
  final bool shimmer;

  ///Make it false if you want maintain the widget in the tree.
  final bool dismissible;

  final bool vibrationFlag;

  ///The offset threshold the item has to be dragged in order to be considered
  ///dismissed e.g. if it is 0.4, then the item has to be dragged
  /// at least 40% towards one direction to be considered dismissed
  final double dismissThresholds;

  final bool disable;
  final bool? isLtr;
  const SliderButton({
    super.key,
    required this.action,
    this.radius = 100,
    this.boxShadow = const BoxShadow(color: Colors.black, blurRadius: 4),
    this.child,
    this.isLtr,
    this.vibrationFlag = true,
    this.shimmer = true,
    this.height = 70,
    this.buttonSize = 60,
    this.width = 250,
    this.alignLabel = const Alignment(0.0, 0),
    this.backgroundColor = const Color(0xffe0e0e0),
    this.baseColor = Colors.black87,
    this.buttonColor = Colors.white,
    this.highlightedColor = Colors.white,
    this.label,
    this.icon = const Icon(
      Icons.power_settings_new,
      color: Colors.red,
      size: 30.0,
      semanticLabel: 'Text to announce in accessibility modes',
    ),
    this.dismissible = true,
    this.dismissThresholds = 1.0,
    this.disable = false,
  }) : assert(buttonSize <= height);

  @override
  SliderButtonState createState() => SliderButtonState();
}

class SliderButtonState extends State<SliderButton> with SingleTickerProviderStateMixin {
  static const Duration _settleDuration = Duration(milliseconds: 200);
  static const double _flickVelocity = 800;

  late final AnimationController _settle;
  double _progress = 0;
  double _settleFrom = 0;
  double _settleTo = 0;
  double _maxTravel = 1;
  bool _busy = false;
  bool _hidden = false;
  bool _ltr = true;
  VoidCallback? _onSettled;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, duration: _settleDuration)
      ..addListener(_onSettleTick)
      ..addStatusListener(_onSettleStatus);
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _onSettleTick() {
    if (!mounted) return;
    final double t = Curves.easeOut.transform(_settle.value);
    setState(() {
      _progress = _settleFrom + (_settleTo - _settleFrom) * t;
    });
  }

  void _onSettleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    final VoidCallback? done = _onSettled;
    _onSettled = null;
    done?.call();
  }

  void _animateTo(double target, {VoidCallback? onDone}) {
    _settleFrom = _progress;
    _settleTo = target.clamp(0.0, 1.0);
    _onSettled = onDone;
    _settle.forward(from: 0);
  }

  bool _directionLtr() {
    return widget.isLtr ?? Directionality.of(context) == TextDirection.ltr;
  }

  void _onDragStart(DragStartDetails details) {
    if (_busy || widget.disable) return;
    _ltr = _directionLtr();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_busy || widget.disable || _maxTravel <= 0) return;
    final double delta = _ltr ? details.delta.dx : -details.delta.dx;
    setState(() {
      _progress = (_progress + delta / _maxTravel).clamp(0.0, 1.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_busy || widget.disable) return;
    final double velocity = details.primaryVelocity ?? 0;
    final bool flickedForward = _ltr ? velocity > _flickVelocity : velocity < -_flickVelocity;
    final bool passed = _progress >= widget.dismissThresholds || (flickedForward && _progress >= 0.2);
    if (passed) {
      _commit();
    } else {
      _animateTo(0);
    }
  }

  void _onDragCancel() {
    if (_busy || widget.disable) return;
    _animateTo(0);
  }

  void _commit() {
    if (_busy || widget.disable) return;
    _busy = true;
    widget.action();
    _vibrate();
    if (!mounted) return;
    if (widget.dismissible) {
      setState(() => _hidden = true);
      return;
    }
    // The status button is replaced as soon as the order updates. If this
    // same button stays on screen, put the thumb back now instead of holding
    // it at the end until that rebuild.
    _settle.stop();
    _onSettled = null;
    setState(() {
      _progress = 0;
      _busy = false;
    });
  }

  Future<void> _vibrate() async {
    if (!widget.vibrationFlag) return;
    try {
      if (await Vibration.hasVibrator() == true) {
        await Vibration.vibrate(duration: 200);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('$e');
      }
    }
  }

  Widget _label() {
    final Text? label = widget.label;
    if (label == null) return const SizedBox.shrink();
    if (widget.shimmer && !widget.disable && _progress < 0.01) {
      return Shimmer(color: widget.highlightedColor, child: label);
    }
    return label;
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();

    final bool isLtr = _directionLtr();
    final double inset = (widget.height - widget.buttonSize) / 2;
    final Widget thumb = widget.child ?? Container(
      height: widget.buttonSize,
      width: widget.buttonSize,
      decoration: BoxDecoration(
        boxShadow: [widget.boxShadow],
        color: widget.disable ? widget.buttonColor.withValues(alpha: 0.4) : widget.buttonColor,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: Center(child: widget.icon),
    );

    // The previous control only listened on the small thumb, so a swipe
    // that started on the label was dropped.
    Widget track = LayoutBuilder(
      builder: (context, constraints) {
        final double travel = (constraints.maxWidth - widget.buttonSize - (inset * 2)).clamp(0.0, double.infinity);
        _maxTravel = travel;
        final double offset = _progress * travel;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: widget.disable ? null : _onDragStart,
          onHorizontalDragUpdate: widget.disable ? null : _onDragUpdate,
          onHorizontalDragEnd: widget.disable ? null : _onDragEnd,
          onHorizontalDragCancel: widget.disable ? null : _onDragCancel,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.disable ? Theme.of(context).hintColor.withValues(alpha: 0.2) : widget.backgroundColor,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_progress > 0)
                    Positioned(
                      left: isLtr ? 0 : null,
                      right: isLtr ? null : 0,
                      top: 0,
                      bottom: 0,
                      width: inset + offset + widget.buttonSize,
                      child: ColoredBox(color: widget.buttonColor.withValues(alpha: 0.14)),
                    ),
                  IgnorePointer(
                    child: Opacity(
                      opacity: (1 - (_progress * 0.75)).clamp(0.25, 1.0),
                      child: Align(alignment: widget.alignLabel, child: _label()),
                    ),
                  ),
                  Positioned(
                    left: isLtr ? inset + offset : null,
                    right: isLtr ? null : inset + offset,
                    top: inset,
                    width: widget.buttonSize,
                    height: widget.buttonSize,
                    child: thumb,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (widget.disable) {
      track = Tooltip(verticalOffset: 50, message: 'Button is disabled', child: track);
    }

    return Semantics(
      slider: true,
      label: widget.label?.data,
      value: '${(_progress * 100).round()}%',
      child: SizedBox(height: widget.height, width: widget.width, child: track),
    );
  }
}
