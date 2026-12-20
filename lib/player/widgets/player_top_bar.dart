import 'package:flutter/material.dart';
import '../../main.dart';

class PlayerTopBar extends StatelessWidget {
  final String title;
  final String? episodeSubtitle;
  final String qualityLabel;
  final String hdrTag;
  final FocusNode? backFocusNode;
  final VoidCallback onBack;
  final VoidCallback onLock;
  final VoidCallback onOpenSettings;

  const PlayerTopBar({
    super.key,
    required this.title,
    this.episodeSubtitle,
    required this.qualityLabel,
    required this.hdrTag,
    this.backFocusNode,
    required this.onBack,
    required this.onLock,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final badges = <String>[
      if (qualityLabel.isNotEmpty) qualityLabel,
      if (hdrTag.isNotEmpty) hdrTag,
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xD8000000), Color(0x66000000), Colors.transparent],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 12,
        20,
        24,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          LiquidTap(
            focusNode: backFocusNode,
            onTap: onBack,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(24),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withAlpha(32)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                    color: Colors.white,
                  ),
                ),
                if (episodeSubtitle != null && episodeSubtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    episodeSubtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (badges.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: hdrTag.isNotEmpty ? const Color(0x38E50914) : Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: hdrTag.isNotEmpty ? const Color(0xBBE50914) : Colors.white.withAlpha(42),
                ),
              ),
              child: Text(
                badges.join(' • '),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: Colors.white,
                ),
              ),
            ),
          const SizedBox(width: 8),
          LiquidTap(
            onTap: onLock,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.lock_outline_rounded, size: 19, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          LiquidTap(
            onTap: onOpenSettings,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.settings_rounded, size: 20, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
