import 'package:flutter/material.dart';
import '../../main.dart';

class QualityPanel extends StatelessWidget {
  final List<QualityVariant> variants;
  final int activeIndex;
  final bool autoSelected;
  final void Function(int index, bool isAuto) onSelect;

  const QualityPanel({
    super.key,
    required this.variants,
    required this.activeIndex,
    required this.autoSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasMultiple = variants.length > 1;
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
              const Text('Video Quality', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                hasMultiple
                    ? 'Select from actual streams provided by the source'
                    : 'Only one direct stream is available for this title',
                style: const TextStyle(fontSize: 12, color: Colors.white54),
              ),
              const SizedBox(height: 14),
              if (hasMultiple)
                _tile(
                  title: 'Auto (Recommended)',
                  subtitle: 'Optimal resolution for smooth playback',
                  selected: autoSelected,
                  autofocus: DeviceEnv.isTv && autoSelected,
                  onTap: () {
                    onSelect(activeIndex, true);
                    Navigator.pop(context);
                  },
                ),
              ...List.generate(variants.length, (i) {
                final v = variants[i];
                final selected = (!autoSelected && i == activeIndex) || (!hasMultiple && i == 0);
                final sizeStr = v.sizeBytes > 0 ? fmtBytes(v.sizeBytes) : '';
                final sub = [sizeStr, v.extraTags].where((s) => s.isNotEmpty).join(' • ');
                return _tile(
                  title: v.qualityLabel,
                  subtitle: sub.isEmpty ? 'Direct stream' : sub,
                  selected: selected,
                  autofocus: DeviceEnv.isTv && selected,
                  onTap: () {
                    onSelect(i, false);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile({
    required String title,
    required String subtitle,
    required bool selected,
    required bool autofocus,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LiquidTap(
        autofocus: autofocus,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? const Color(0x2EE50914) : Colors.white.withAlpha(10),
            border: Border.all(color: selected ? const Color(0xBBE50914) : Colors.white12),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: selected ? const Color(0xFFE50914) : Colors.white38,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 14, fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.white60)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
