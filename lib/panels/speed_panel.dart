import 'package:flutter/material.dart';
import '../../main.dart';

class SpeedPanel extends StatelessWidget {
  final double currentSpeed;
  final ValueChanged<double> onSelect;

  const SpeedPanel({
    super.key,
    required this.currentSpeed,
    required this.onSelect,
  });

  static const List<double> speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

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
            const Text('Playback Speed', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: speeds.map((s) {
                final active = (currentSpeed - s).abs() < 0.01;
                return LiquidTap(
                  autofocus: DeviceEnv.isTv && active,
                  onTap: () {
                    onSelect(s);
                    Navigator.pop(context);
                  },
                  child: Container(
                    width: 78,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: active ? const Color(0xFFE50914) : Colors.white.withAlpha(14),
                      border: Border.all(color: active ? Colors.white : Colors.white24),
                    ),
                    child: Center(
                      child: Text(
                        s == 1.0 ? '1.0x' : '${s}x',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
