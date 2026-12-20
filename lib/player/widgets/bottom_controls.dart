import 'package:flutter/material.dart';
import '../../main.dart';

class BottomControlsBar extends StatelessWidget {
  final String qualityLabel;
  final bool showQuality;
  final double speed;
  final BoxFit videoFit;
  final bool isLandscape;
  final bool showEpisodes;
  final bool showNextEpisode;
  final FocusNode Function(String key) pillFocusFor;
  final VoidCallback onSpeed;
  final VoidCallback onQuality;
  final VoidCallback onAudio;
  final VoidCallback onSubtitles;
  final VoidCallback onCycleFit;
  final VoidCallback onToggleOrientationOrFullscreen;
  final VoidCallback onEpisodes;
  final VoidCallback onNextEpisode;

  const BottomControlsBar({
    super.key,
    required this.qualityLabel,
    required this.showQuality,
    required this.speed,
    required this.videoFit,
    required this.isLandscape,
    required this.showEpisodes,
    required this.showNextEpisode,
    required this.pillFocusFor,
    required this.onSpeed,
    required this.onQuality,
    required this.onAudio,
    required this.onSubtitles,
    required this.onCycleFit,
    required this.onToggleOrientationOrFullscreen,
    required this.onEpisodes,
    required this.onNextEpisode,
  });

  Widget _actionChip({
    required String keyId,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool accent = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: LiquidTap(
        focusNode: pillFocusFor(keyId),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: accent ? const Color(0x38E50914) : Colors.white.withAlpha(18),
            border: Border.all(
              color: accent ? const Color(0xAAE50914) : Colors.white.withAlpha(30),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fitLabel = videoFit == BoxFit.contain ? 'Fit' : (videoFit == BoxFit.cover ? 'Zoom' : 'Fill');
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (showQuality)
            _actionChip(
              keyId: 'quality',
              icon: Icons.high_quality_rounded,
              label: qualityLabel,
              onTap: onQuality,
            ),
          _actionChip(
            keyId: 'audio',
            icon: Icons.graphic_eq_rounded,
            label: 'Audio',
            onTap: onAudio,
          ),
          _actionChip(
            keyId: 'subtitles',
            icon: Icons.closed_caption_rounded,
            label: 'Subtitles',
            onTap: onSubtitles,
          ),
          _actionChip(
            keyId: 'speed',
            icon: Icons.speed_rounded,
            label: '${speed}x',
            accent: (speed - 1.0).abs() > 0.01,
            onTap: onSpeed,
          ),
          _actionChip(
            keyId: 'fit',
            icon: Icons.aspect_ratio_rounded,
            label: fitLabel,
            onTap: onCycleFit,
          ),
          if (showEpisodes)
            _actionChip(
              keyId: 'episodes',
              icon: Icons.playlist_play_rounded,
              label: 'Episodes',
              onTap: onEpisodes,
            ),
          if (showNextEpisode)
            _actionChip(
              keyId: 'next_ep',
              icon: Icons.skip_next_rounded,
              label: 'Next Ep',
              accent: true,
              onTap: onNextEpisode,
            ),
          if (!DeviceEnv.isTv)
            _actionChip(
              keyId: 'orient',
              icon: DeviceEnv.isDesktop
                  ? (DesktopWindowBridge.isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded)
                  : (isLandscape ? Icons.screen_rotation_rounded : Icons.fullscreen_rounded),
              label: DeviceEnv.isDesktop
                  ? (DesktopWindowBridge.isFullscreen ? 'Exit Full' : 'Fullscreen')
                  : (isLandscape ? 'Portrait' : 'Landscape'),
              onTap: onToggleOrientationOrFullscreen,
            ),
        ],
      ),
    );
  }
}
