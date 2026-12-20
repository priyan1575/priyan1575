import 'package:flutter/material.dart';
import '../../main.dart';

class CenterControls extends StatelessWidget {
  final bool isPlaying;
  final bool isBuffering;
  final FocusNode? rewindFocusNode;
  final FocusNode? playPauseFocusNode;
  final FocusNode? forwardFocusNode;
  final VoidCallback onRewind10;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onForward10;

  const CenterControls({
    super.key,
    required this.isPlaying,
    required this.isBuffering,
    this.rewindFocusNode,
    this.playPauseFocusNode,
    this.forwardFocusNode,
    required this.onRewind10,
    required this.onTogglePlayPause,
    required this.onForward10,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 520;
    final double sideSize = isCompact ? 54 : 62;
    final double playSize = isCompact ? 72 : 82;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        LiquidTap(
          focusNode: rewindFocusNode,
          onTap: onRewind10,
          child: Container(
            width: sideSize,
            height: sideSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withAlpha(115),
              border: Border.all(color: Colors.white.withAlpha(42)),
            ),
            child: const Icon(Icons.replay_10_rounded, size: 30, color: Colors.white),
          ),
        ),
        SizedBox(width: isCompact ? 28 : 44),
        SizedBox(
          width: playSize,
          height: playSize,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: isBuffering ? 0.0 : 1.0,
            child: IgnorePointer(
              ignoring: isBuffering,
              child: LiquidTap(
                focusNode: playPauseFocusNode,
                autofocus: DeviceEnv.isTv,
                onTap: onTogglePlayPause,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withAlpha(140),
                    border: Border.all(color: Colors.white.withAlpha(70), width: 1.4),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: Icon(
                        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        key: ValueKey<bool>(isPlaying),
                        size: isCompact ? 42 : 48,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: isCompact ? 28 : 44),
        LiquidTap(
          focusNode: forwardFocusNode,
          onTap: onForward10,
          child: Container(
            width: sideSize,
            height: sideSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withAlpha(115),
              border: Border.all(color: Colors.white.withAlpha(42)),
            ),
            child: const Icon(Icons.forward_10_rounded, size: 30, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
