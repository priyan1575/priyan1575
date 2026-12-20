import 'dart:math';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../controller/player_controller.dart';

class PlayerSeekBar extends StatefulWidget {
  final ValueListenable<Duration> posListenable;
  final ValueListenable<Duration> bufListenable;
  final ValueListenable<Duration> durListenable;
  final List<PlayerChapterMarker> chapters;
  final VoidCallback onScrubStart;
  final ValueChanged<Duration> onScrubUpdate;
  final ValueChanged<Duration> onScrubEnd;

  const PlayerSeekBar({
    super.key,
    required this.posListenable,
    required this.bufListenable,
    required this.durListenable,
    required this.chapters,
    required this.onScrubStart,
    required this.onScrubUpdate,
    required this.onScrubEnd,
  });

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  bool _dragging = false;
  double _dragSec = 0.0;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Duration>(
      valueListenable: widget.posListenable,
      builder: (_, livePos, __) {
        return ValueListenableBuilder<Duration>(
          valueListenable: widget.durListenable,
          builder: (_, liveDur, __) {
            return ValueListenableBuilder<Duration>(
              valueListenable: widget.bufListenable,
              builder: (_, liveBuf, __) {
                final double maxSec = max(1, liveDur.inSeconds).toDouble();
                final Duration dispPos = _dragging ? Duration(seconds: _dragSec.round()) : livePos;
                final double curSec = dispPos.inSeconds.toDouble().clamp(0.0, maxSec);
                final double bufSec = liveBuf.inSeconds.toDouble().clamp(curSec, maxSec);
                final Duration remaining = liveDur > dispPos ? (liveDur - dispPos) : Duration.zero;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_dragging)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xDD111520),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            fmtDuration(dispPos),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                        ),
                      ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        if (widget.chapters.isNotEmpty && liveDur.inSeconds > 0)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: CustomPaint(
                                  painter: _ChapterTickPainter(
                                    chapters: widget.chapters,
                                    totalSeconds: maxSec,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: _dragging ? 5.0 : 3.5,
                            activeTrackColor: const Color(0xFFE50914),
                            secondaryActiveTrackColor: Colors.white54,
                            inactiveTrackColor: Colors.white24,
                            thumbColor: const Color(0xFFE50914),
                            thumbShape: RoundSliderThumbShape(enabledThumbRadius: _dragging ? 8.5 : 6.5),
                            overlayColor: const Color(0x33E50914),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                          ),
                          child: ExcludeFocus(
                            excluding: DeviceEnv.isTv,
                            child: Slider(
                              value: curSec,
                              secondaryTrackValue: bufSec,
                              max: maxSec,
                              onChangeStart: (v) {
                                setState(() {
                                  _dragging = true;
                                  _dragSec = v;
                                });
                                widget.onScrubStart();
                              },
                              onChanged: (v) {
                                setState(() => _dragSec = v);
                                widget.onScrubUpdate(Duration(seconds: v.round()));
                              },
                              onChangeEnd: (v) {
                                final target = Duration(seconds: v.round());
                                setState(() => _dragging = false);
                                widget.onScrubEnd(target);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            fmtDuration(dispPos),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            '-${fmtDuration(remaining)}  /  ${fmtDuration(liveDur)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ChapterTickPainter extends CustomPainter {
  final List<PlayerChapterMarker> chapters;
  final double totalSeconds;
  _ChapterTickPainter({required this.chapters, required this.totalSeconds});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(210)
      ..strokeWidth = 2.0;
    final cy = size.height / 2;
    for (final ch in chapters) {
      for (final boundary in [ch.start, ch.end]) {
        final frac = (boundary.inSeconds / totalSeconds).clamp(0.0, 1.0);
        if (frac <= 0.01 || frac >= 0.99) continue;
        final x = size.width * frac;
        canvas.drawLine(Offset(x, cy - 4), Offset(x, cy + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChapterTickPainter oldDelegate) =>
      oldDelegate.totalSeconds != totalSeconds || oldDelegate.chapters != chapters;
}
