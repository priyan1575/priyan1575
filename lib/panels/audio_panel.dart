import 'package:flutter/material.dart';
import '../../main.dart';
import '../controller/player_controller.dart';

class AudioPanel extends StatefulWidget {
  final List<PlayerTrackItem> tracks;
  final String selectedId;
  final double audioBoost;
  final double audioDelay;
  final bool supportsAudioDelay;
  final ValueChanged<String> onSelectTrack;
  final ValueChanged<double> onChangeBoost;
  final ValueChanged<double> onChangeDelay;

  const AudioPanel({
    super.key,
    required this.tracks,
    required this.selectedId,
    required this.audioBoost,
    required this.audioDelay,
    required this.supportsAudioDelay,
    required this.onSelectTrack,
    required this.onChangeBoost,
    required this.onChangeDelay,
  });

  @override
  State<AudioPanel> createState() => _AudioPanelState();
}

class _AudioPanelState extends State<AudioPanel> {
  late String _selId;
  late double _boost;
  late double _delay;

  @override
  void initState() {
    super.initState();
    _selId = widget.selectedId;
    _boost = widget.audioBoost;
    _delay = widget.audioDelay;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF20D111B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Audio Tracks', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              if (widget.tracks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Default stream audio active', style: TextStyle(color: Colors.white60)),
                )
              else
                ...widget.tracks.map((t) {
                  final active = t.id == _selId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: LiquidTap(
                      autofocus: DeviceEnv.isTv && active,
                      onTap: () {
                        setState(() => _selId = t.id);
                        widget.onSelectTrack(t.id);
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: active ? const Color(0x2EE50914) : Colors.white.withAlpha(10),
                          border: Border.all(color: active ? const Color(0xBBE50914) : Colors.white12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              active ? Icons.check_circle_rounded : Icons.circle_outlined,
                              size: 19,
                              color: active ? const Color(0xFFE50914) : Colors.white38,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                t.title.isNotEmpty ? t.title : t.id,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w500),
                              ),
                            ),
                            if (t.language.isNotEmpty)
                              Text(
                                t.language.toUpperCase(),
                                style: const TextStyle(fontSize: 11, color: Colors.white54, fontWeight: FontWeight.w700),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 14),
              const Text('Volume Boost', style: TextStyle(fontSize: 12.5, color: Colors.white70, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: <double>[1.0, 1.5, 2.0].map((m) {
                  final active = (_boost - m).abs() < 0.05;
                  return ChoiceChip(
                    label: Text('${(m * 100).round()}%'),
                    selected: active,
                    selectedColor: const Color(0xFFE50914),
                    onSelected: (_) {
                      setState(() => _boost = m);
                      widget.onChangeBoost(m);
                    },
                  );
                }).toList(),
              ),
              if (widget.supportsAudioDelay) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Audio Sync: ${_delay >= 0 ? "+" : ""}${_delay.toStringAsFixed(1)}s',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () {
                            final next = (_delay - 0.1).clamp(-2.0, 2.0);
                            setState(() => _delay = next);
                            widget.onChangeDelay(next);
                          },
                          child: const Text('-0.1s'),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          onPressed: () {
                            setState(() => _delay = 0.0);
                            widget.onChangeDelay(0.0);
                          },
                          child: const Text('Reset'),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          onPressed: () {
                            final next = (_delay + 0.1).clamp(-2.0, 2.0);
                            setState(() => _delay = next);
                            widget.onChangeDelay(next);
                          },
                          child: const Text('+0.1s'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
