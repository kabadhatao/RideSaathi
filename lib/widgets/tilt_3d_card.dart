import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Reusable 3D perspective tilt card.
/// Tilt uses [Listener] so it does NOT steal taps from nested buttons.
class Tilt3DCard extends StatefulWidget {
  const Tilt3DCard({
    super.key,
    required this.child,
    this.maxTilt = 0.18,
    this.borderRadius = 24,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.backgroundColor = AppColors.card,
    this.enableSheen = true,
    this.shadows,
  });

  final Widget child;
  final double maxTilt;
  final double borderRadius;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final bool enableSheen;
  final List<BoxShadow>? shadows;

  @override
  State<Tilt3DCard> createState() => _Tilt3DCardState();
}

class _Tilt3DCardState extends State<Tilt3DCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  double _dx = 0;
  double _dy = 0;
  Offset _sheen = Offset.zero;
  Size _size = Size.zero;
  int? _activePointer;
  Offset _downPos = Offset.zero;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _resetController.addListener(_onResetTick);
  }

  void _onResetTick() {
    if (!mounted) return;
    final t = Curves.easeOutCubic.transform(_resetController.value);
    setState(() {
      _dx = _dx * (1 - t);
      _dy = _dy * (1 - t);
      _sheen = Offset.lerp(_sheen, Offset.zero, t) ?? Offset.zero;
    });
  }

  @override
  void dispose() {
    _resetController.removeListener(_onResetTick);
    _resetController.dispose();
    super.dispose();
  }

  void _updateTilt(Offset local) {
    if (!mounted || _size == Size.zero) return;
    final nx = ((local.dx / _size.width) - 0.5) * 2;
    final ny = ((local.dy / _size.height) - 0.5) * 2;
    setState(() {
      _dx = ny.clamp(-1.0, 1.0) * widget.maxTilt;
      _dy = -nx.clamp(-1.0, 1.0) * widget.maxTilt;
      _sheen = local;
    });
  }

  void _resetTilt() {
    _activePointer = null;
    _dragging = false;
    if (!mounted) return;
    _resetController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateX(_dx)
      ..rotateY(_dy);

    return Listener(
      behavior: HitTestBehavior.deferToChild,
      onPointerDown: (event) {
        _activePointer = event.pointer;
        _downPos = event.localPosition;
        _dragging = false;
        _resetController.stop();
      },
      onPointerMove: (event) {
        if (_activePointer != event.pointer) return;
        final delta = event.localPosition - _downPos;
        if (!_dragging && delta.distance > 12) {
          _dragging = true;
        }
        if (_dragging) {
          _updateTilt(event.localPosition);
        }
      },
      onPointerUp: (event) {
        if (_activePointer == event.pointer) _resetTilt();
      },
      onPointerCancel: (_) => _resetTilt(),
      child: Transform(
        alignment: Alignment.center,
        transform: matrix,
        filterQuality: FilterQuality.low,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final nextSize = Size(
              constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : MediaQuery.sizeOf(context).width,
              constraints.maxHeight.isFinite ? constraints.maxHeight : 180,
            );
            if (_size != nextSize) {
              _size = nextSize;
            }

            return Material(
              color: widget.backgroundColor,
              elevation: 0,
              shadowColor: Colors.transparent,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                splashColor: AppColors.lime.withValues(alpha: 0.14),
                highlightColor: AppColors.charcoal.withValues(alpha: 0.04),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    boxShadow: widget.shadows ?? AppShadows.soft,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 1,
                    ),
                  ),
                  child: Padding(
                    padding: widget.padding,
                    child: Stack(
                      children: [
                        widget.child,
                        if (widget.enableSheen && _sheen != Offset.zero)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: Alignment(
                                      ((_sheen.dx /
                                                  (_size.width == 0
                                                      ? 1
                                                      : _size.width)) -
                                              0.5) *
                                          2,
                                      ((_sheen.dy /
                                                  (_size.height == 0
                                                      ? 1
                                                      : _size.height)) -
                                              0.5) *
                                          2,
                                    ),
                                    radius: 0.85,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.28),
                                      Colors.white.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
