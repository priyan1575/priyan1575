import 'package:flutter/material.dart';

class PlayerGestureLayer extends StatefulWidget {
  final bool locked;
  final VoidCallback onSingleTap;
  final ValueChanged<bool> onDoubleTapSide;
  final VoidCallback? onVerticalDragBegin;
  final ValueChanged<double> onBrightnessDelta;
  final ValueChanged<double> onVolumeDelta;
  final VoidCallback onHorizontalScrubStart;
  final ValueChanged<double> onHorizontalScrubDelta;
  final VoidCallback onHorizontalScrubEnd;
  final VoidCallback onLongPress2xStart;
  final VoidCallback onLongPress2xEnd;

  const PlayerGestureLayer({
    super.key,
    required this.locked,
    required this.onSingleTap,
    required this.onDoubleTapSide,
    this.onVerticalDragBegin,
    required this.onBrightnessDelta,
    required this.onVolumeDelta,
    required this.onHorizontalScrubStart,
    required this.onHorizontalScrubDelta,
    required this.onHorizontalScrubEnd,
    required this.onLongPress2xStart,
    required this.onLongPress2xEnd,
  });

  @override
  State<PlayerGestureLayer> createState() => _PlayerGestureLayerState();
}

class _PlayerGestureLayerState extends State<PlayerGestureLayer> {
  bool _draggingLeft = true;
  bool _ignoreEdgeGesture = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onSingleTap,
      onDoubleTapDown: (d) {
        if (widget.locked) return;
        final w = MediaQuery.sizeOf(context).width;
        widget.onDoubleTapSide(d.localPosition.dx < w / 2);
      },
      onLongPressStart: (_) {
        if (!widget.locked) widget.onLongPress2xStart();
      },
      onLongPressEnd: (_) => widget.onLongPress2xEnd(),
      onLongPressCancel: widget.onLongPress2xEnd,
      onVerticalDragStart: (d) {
        final size = MediaQuery.sizeOf(context);
        _ignoreEdgeGesture = d.globalPosition.dy < 44 || d.globalPosition.dy > size.height - 44;
        _draggingLeft = d.globalPosition.dx < size.width / 2;
        if (!widget.locked && !_ignoreEdgeGesture) {
          widget.onVerticalDragBegin?.call();
        }
      },
      onVerticalDragUpdate: (d) {
        if (widget.locked || _ignoreEdgeGesture) return;
        final h = MediaQuery.sizeOf(context).height;
        final delta = -d.delta.dy / (h * 0.65);
        if (_draggingLeft) {
          widget.onBrightnessDelta(delta);
        } else {
          widget.onVolumeDelta(delta);
        }
      },
      onHorizontalDragStart: (d) {
        final size = MediaQuery.sizeOf(context);
        _ignoreEdgeGesture = d.globalPosition.dx < 28 || d.globalPosition.dx > size.width - 28;
        if (!widget.locked && !_ignoreEdgeGesture) {
          widget.onHorizontalScrubStart();
        }
      },
      onHorizontalDragUpdate: (d) {
        if (widget.locked || _ignoreEdgeGesture) return;
        widget.onHorizontalScrubDelta(d.delta.dx);
      },
      onHorizontalDragEnd: (_) {
        if (!widget.locked && !_ignoreEdgeGesture) {
          widget.onHorizontalScrubEnd();
        }
      },
    );
  }
}
