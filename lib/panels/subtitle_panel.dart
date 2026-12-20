import 'package:flutter/material.dart';
import '../../main.dart';
import '../controller/player_controller.dart';

class SubtitlePanel extends StatefulWidget {
  final List<PlayerTrackItem> tracks;
  final String selectedId;
  final SubtitleStyleState style;
  final ValueChanged<String> onSelectTrack;
  final ValueChanged<SubtitleStyleState> onStyleChanged;

  const SubtitlePanel({
    super.key,
    required this.tracks,
    required this.selectedId,
    required this.style,
    required this.onSelectTrack,
    required this.onStyleChanged,
  });

  @override
  State<SubtitlePanel> createState() => _SubtitlePanelState();
}

class _SubtitlePanelState extends State<SubtitlePanel> {
  late String _selId;
  late SubtitleStyleState _style;

  @override
  void initState() {
    super.initState();
    _selId = widget.selectedId;
    _style = widget.style;
  }

  void _updateStyle(SubtitleStyleState next) {
    setState(() => _style = next);
    widget.onStyleChanged(next);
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
              const Text('Subtitles & Appearance', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF06080D),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    color: _style.bgColor,
                    child: Text(
                      'Subtitle Preview • CineVault',
                      style: TextStyle(
                        fontSize: _style.fontSize.clamp(16.0, 28.0),
                        color: _style.textColor,
                        fontWeight: FontWeight.w700,
                        shadows: _style.edgeIndex == 2
                            ? null
                            : const [Shadow(color: Colors.black, blurRadius: 3, offset: Offset(1, 1))],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...widget.tracks.map((s) {
                final active = s.id == _selId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: LiquidTap(
                    autofocus: DeviceEnv.isTv && active,
                    onTap: () {
                      setState(() => _selId = s.id);
                      widget.onSelectTrack(s.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: active ? const Color(0x2EE50914) : Colors.white.withAlpha(10),
                        border: Border.all(color: active ? const Color(0xBBE50914) : Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            active ? Icons.check_circle_rounded : Icons.circle_outlined,
                            size: 18,
                            color: active ? const Color(0xFFE50914) : Colors.white38,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.id == 'no' ? 'Off' : (s.title.isNotEmpty ? s.title : s.id),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              _sectionLabel('Size'),
              Wrap(
                spacing: 8,
                children: <MapEntry<String, double>>[
                  const MapEntry('Small', 19.0),
                  const MapEntry('Medium', 24.0),
                  const MapEntry('Large', 30.0),
                  const MapEntry('XL', 36.0),
                ].map((e) {
                  return ChoiceChip(
                    label: Text(e.key),
                    selected: (_style.fontSize - e.value).abs() < 1.0,
                    selectedColor: const Color(0xFFE50914),
                    onSelected: (_) => _updateStyle(_style.copyWith(fontSize: e.value)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              _sectionLabel('Color'),
              Wrap(
                spacing: 8,
                children: ['White', 'Yellow', 'Cyan', 'Green'].asMap().entries.map((e) {
                  return ChoiceChip(
                    label: Text(e.value),
                    selected: _style.colorIndex == e.key,
                    selectedColor: const Color(0xFFE50914),
                    onSelected: (_) => _updateStyle(_style.copyWith(colorIndex: e.key)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              _sectionLabel('Background & Outline'),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ...['No Box', 'Soft Box', 'Solid Box'].asMap().entries.map((e) => ChoiceChip(
                        label: Text(e.value),
                        selected: _style.bgOpacityIndex == e.key,
                        selectedColor: const Color(0xFFE50914),
                        onSelected: (_) => _updateStyle(_style.copyWith(bgOpacityIndex: e.key)),
                      )),
                  ...['Outline', 'Shadow', 'Clean'].asMap().entries.map((e) => ChoiceChip(
                        label: Text(e.value),
                        selected: _style.edgeIndex == e.key,
                        selectedColor: const Color(0xFF2563EB),
                        onSelected: (_) => _updateStyle(_style.copyWith(edgeIndex: e.key)),
                      )),
                ],
              ),
              const SizedBox(height: 10),
              _sectionLabel('Vertical Position'),
              Wrap(
                spacing: 8,
                children: ['Low', 'Standard', 'Raised'].asMap().entries.map((e) {
                  return ChoiceChip(
                    label: Text(e.value),
                    selected: _style.positionIndex == e.key,
                    selectedColor: const Color(0xFFE50914),
                    onSelected: (_) => _updateStyle(_style.copyWith(positionIndex: e.key)),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w700)),
      );
}
