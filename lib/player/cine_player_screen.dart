import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../main.dart';
import 'controller/player_controller.dart';
import 'panels/audio_panel.dart';
import 'panels/quality_panel.dart';
import 'panels/speed_panel.dart';
import 'panels/subtitle_panel.dart';
import 'widgets/bottom_controls.dart';
import 'widgets/center_controls.dart';
import 'widgets/gesture_layer.dart';
import 'widgets/player_seekbar.dart';
import 'widgets/player_top_bar.dart';

class CinePlayerScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final List<EpisodeGroup> episodes;
  final int startEpisodeIndex;
  final int? startVariantIndex;
  final int serverSeasonIndex;
  final Duration? initialSeekPosition;
  final Map<int, EpisodeMeta> episodeMeta;
  final String token;
  final List<String> relays;
  final String deviceId;
  final String userName;
  final String phoneModel;
  final String? offlineFilePath;

  const CinePlayerScreen({
    super.key,
    required this.item,
    required this.episodes,
    required this.startEpisodeIndex,
    this.startVariantIndex,
    this.serverSeasonIndex = 0,
    this.initialSeekPosition,
    this.episodeMeta = const <int, EpisodeMeta>{},
    required this.token,
    required this.relays,
    required this.deviceId,
    required this.userName,
    this.phoneModel = 'Android',
    this.offlineFilePath,
  });

  @override
  State<CinePlayerScreen> createState() => _CinePlayerScreenState();
}

class _CinePlayerScreenState extends State<CinePlayerScreen> with WidgetsBindingObserver {
  late final CinePlayerController _ctrl;

  bool _showControls = false;
  bool _locked = false;
  Timer? _hideTimer;

  bool _showBrightnessHud = false;
  bool _showVolumeHud = false;
  Timer? _hudTimer;
  String _seekFeedbackText = '';
  bool _seekFeedbackLeft = false;
  Timer? _seekFeedbackTimer;
  bool _horizontalScrubbing = false;
  Duration _scrubStartPos = Duration.zero;
  Duration _scrubTargetPos = Duration.zero;
  int _lastHoverMs = 0;

  final FocusNode _rootFocus = FocusNode();
  final FocusNode _backFocus = FocusNode();
  final FocusNode _rewFocus = FocusNode();
  final FocusNode _playPauseFocus = FocusNode();
  final FocusNode _fwdFocus = FocusNode();
  final Map<String, FocusNode> _pillNodes = {};
  final List<FocusNode> _pillOrder = [];
  int _lastPillIdx = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (DeviceEnv.isTv) TvRemoteController.pushNavOverride(_tvNav);
    TvRemoteController.inPlayer = true;
    TvRemoteController.playerControlsVisible = false;

    _ctrl = CinePlayerController(
      item: widget.item,
      episodes: widget.episodes,
      startEpisodeIndex: widget.startEpisodeIndex,
      startVariantIndex: widget.startVariantIndex,
      serverSeasonIndex: widget.serverSeasonIndex,
      initialSeekPosition: widget.initialSeekPosition,
      episodeMeta: widget.episodeMeta,
      token: widget.token,
      relays: widget.relays,
      deviceId: widget.deviceId,
      userName: widget.userName,
      phoneModel: widget.phoneModel,
      offlineFilePath: widget.offlineFilePath,
    );
    _ctrl.addListener(_onControllerChanged);
    unawaited(_ctrl.init());
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _ctrl.persistProgressNow();
    } else if (state == AppLifecycleState.resumed && Platform.isAndroid && !DeviceEnv.isTv) {
      unawaited(FlutterDisplayMode.setHighRefreshRate().catchError((_) {}));
    }
  }

  @override
  void dispose() {
    TvRemoteController.popNavOverride(_tvNav);
    TvRemoteController.inPlayer = false;
    TvRemoteController.resetModal();
    TvRemoteController.playerControlsVisible = false;
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _hudTimer?.cancel();
    _seekFeedbackTimer?.cancel();
    _ctrl.removeListener(_onControllerChanged);
    _ctrl.dispose();
    _rootFocus.dispose();
    _backFocus.dispose();
    _rewFocus.dispose();
    _playPauseFocus.dispose();
    _fwdFocus.dispose();
    for (final n in _pillNodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    if (!_ctrl.playing || !_showControls || _locked || TvRemoteController.sheetOpen) return;
    _hideTimer = Timer(Duration(seconds: DeviceEnv.isTv ? 5 : 4), () {
      if (mounted && _ctrl.playing && _showControls && !TvRemoteController.sheetOpen) {
        setState(() => _showControls = false);
        if (DeviceEnv.isTv) _rootFocus.requestFocus();
      }
    });
  }

  void _toggleControls() {
    _hideTimer?.cancel();
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _scheduleAutoHide();
      if (DeviceEnv.isTv) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _showControls && _playPauseFocus.canRequestFocus) {
            _playPauseFocus.requestFocus();
          }
        });
      }
    } else if (DeviceEnv.isTv) {
      _rootFocus.requestFocus();
    }
  }

  void _flashHud({bool brightness = false, bool volume = false}) {
    _hudTimer?.cancel();
    setState(() {
      _showBrightnessHud = brightness;
      _showVolumeHud = volume;
    });
    _hudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() {
          _showBrightnessHud = false;
          _showVolumeHud = false;
        });
      }
    });
  }

  void _flashSeek(bool isLeft) {
    if (!DeviceEnv.isDesktop) HapticFeedback.lightImpact();
    _seekFeedbackTimer?.cancel();
    setState(() {
      _seekFeedbackLeft = isLeft;
      _seekFeedbackText = isLeft ? '-10s' : '+10s';
    });
    _seekFeedbackTimer = Timer(const Duration(milliseconds: 620), () {
      if (mounted) setState(() => _seekFeedbackText = '');
    });
  }

  Future<void> _showSheet(WidgetBuilder builder) async {
    _hideTimer?.cancel();
    TvRemoteController.enterModal();
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black54,
        builder: builder,
      );
    } finally {
      TvRemoteController.exitModal();
      if (mounted && _showControls) _scheduleAutoHide();
    }
  }

  void _openQualityPanel() {
    final ep = _ctrl.currentEpisode;
    if (ep == null || ep.variants.isEmpty) return;
    unawaited(_showSheet((_) => QualityPanel(
          variants: ep.variants,
          activeIndex: _ctrl.varIdx,
          autoSelected: _ctrl.autoQualitySelected,
          onSelect: (idx, isAuto) => _ctrl.selectQualityVariant(variantIndex: idx, isAuto: isAuto),
        )));
  }

  void _openAudioPanel() {
    unawaited(_showSheet((_) => AudioPanel(
          tracks: _ctrl.audioTracks,
          selectedId: _ctrl.selectedAudioId,
          audioBoost: _ctrl.audioBoost,
          audioDelay: _ctrl.audioDelay,
          supportsAudioDelay: !_ctrl.useNativeMedia3,
          onSelectTrack: _ctrl.selectAudioTrack,
          onChangeBoost: _ctrl.setAudioBoost,
          onChangeDelay: _ctrl.setAudioDelay,
        )));
  }

  void _openSubtitlePanel() {
    unawaited(_showSheet((_) => SubtitlePanel(
          tracks: _ctrl.subtitleTracks,
          selectedId: _ctrl.selectedSubId,
          style: _ctrl.subStyle,
          onSelectTrack: _ctrl.selectSubtitleTrack,
          onStyleChanged: (s) => _ctrl.applySubtitleStyle(s),
        )));
  }

  void _openSpeedPanel() {
    unawaited(_showSheet((_) => SpeedPanel(
          currentSpeed: _ctrl.rate,
          onSelect: _ctrl.setSpeed,
        )));
  }

  void _openEpisodesSheet() {
    if (!_ctrl.isEpisodicContent) return;
    unawaited(_showSheet((ctx) => Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
          decoration: const BoxDecoration(
            color: Color(0xF20D111B),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: Colors.white12)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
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
              const Text('Episodes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: _ctrl.episodes.length,
                  itemBuilder: (_, i) {
                    final ep = _ctrl.episodes[i];
                    final active = i == _ctrl.epIdx;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LiquidTap(
                        autofocus: DeviceEnv.isTv && active,
                        onTap: () {
                          Navigator.pop(ctx);
                          if (i != _ctrl.epIdx) {
                            unawaited(_ctrl.openEpisode(i, keepQualityLabel: _ctrl.currentVariant?.qualityLabel));
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: active ? const Color(0x2EE50914) : Colors.white.withAlpha(10),
                            border: Border.all(color: active ? const Color(0xBBE50914) : Colors.white12),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CineImage(
                                  url: _ctrl.episodeThumbUrl(ep),
                                  width: 96,
                                  height: 54,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'S${ep.season} E${ep.episode} • ${_ctrl.episodeDisplayTitle(ep)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontWeight: active ? FontWeight.w900 : FontWeight.w600),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      ep.variants.map((v) => v.qualityLabel).toSet().join(' • '),
                                      style: const TextStyle(fontSize: 11, color: Colors.white54),
                                    ),
                                  ],
                                ),
                              ),
                              if (active) const Icon(Icons.equalizer_rounded, color: Color(0xFFE50914)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        )));
  }

  FocusNode _pillFocusFor(String key) {
    final node = _pillNodes.putIfAbsent(key, () => FocusNode());
    _pillOrder.add(node);
    return node;
  }

  bool _tvNav(TraversalDirection dir, FocusNode primary) {
    if (!mounted || !DeviceEnv.isTv || !_showControls || _locked) return false;
    final mid = <FocusNode>[_rewFocus, _playPauseFocus, _fwdFocus];
    final mi = mid.indexOf(primary);
    final pi = _pillOrder.indexOf(primary);
    final isBack = identical(primary, _backFocus);
    if (!isBack && mi < 0 && pi < 0) return false;
    _scheduleAutoHide();
    FocusNode? target;
    if (isBack && dir == TraversalDirection.down) {
      target = _playPauseFocus;
    } else if (mi >= 0) {
      if (dir == TraversalDirection.left && mi > 0) target = mid[mi - 1];
      if (dir == TraversalDirection.right && mi < mid.length - 1) target = mid[mi + 1];
      if (dir == TraversalDirection.up) target = _backFocus;
      if (dir == TraversalDirection.down && _pillOrder.isNotEmpty) {
        target = _pillOrder[_lastPillIdx.clamp(0, _pillOrder.length - 1)];
      }
    } else {
      if (dir == TraversalDirection.left && pi > 0) target = _pillOrder[pi - 1];
      if (dir == TraversalDirection.right && pi < _pillOrder.length - 1) target = _pillOrder[pi + 1];
      if (dir == TraversalDirection.up) target = _playPauseFocus;
      final idxNow = target != null ? _pillOrder.indexOf(target) : pi;
      if (idxNow >= 0) _lastPillIdx = idxNow;
    }
    if (target != null && target.canRequestFocus) target.requestFocus();
    return true;
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.goBack) {
      if (_showControls) {
        setState(() => _showControls = false);
        return KeyEventResult.handled;
      }
      _ctrl.persistProgressNow();
      Navigator.maybePop(context);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.mediaPlayPause) {
      if (!_locked) {
        _ctrl.togglePlayPause();
        if (!_showControls) setState(() => _showControls = true);
        _scheduleAutoHide();
      }
      return KeyEventResult.handled;
    }
    if (!_showControls) {
      if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.mediaRewind) {
        if (!_locked) {
          _ctrl.stepSeek(-10, batchForTv: true);
          _flashSeek(true);
        }
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.mediaFastForward) {
        if (!_locked) {
          _ctrl.stepSeek(10, batchForTv: true);
          _flashSeek(false);
        }
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.select ||
          k == LogicalKeyboardKey.enter ||
          k == LogicalKeyboardKey.arrowUp ||
          k == LogicalKeyboardKey.arrowDown) {
        _toggleControls();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Widget _buildVideoSurface() {
    if (!_ctrl.engineChecked) return const ColoredBox(color: Colors.black);
    if (_ctrl.useNativeMedia3) {
      return _ctrl.cachedNativeSurface ?? const ColoredBox(color: Colors.black);
    }
    final mc = _ctrl.mediaKitController;
    if (mc == null) return const ColoredBox(color: Colors.black);
    final st = _ctrl.subStyle;
    return Video(
      controller: mc,
      controls: NoVideoControls,
      fit: _ctrl.videoFit,
      subtitleViewConfiguration: SubtitleViewConfiguration(
        style: TextStyle(
          height: 1.35,
          fontSize: st.fontSize,
          color: st.textColor,
          fontWeight: FontWeight.w700,
          backgroundColor: st.bgColor,
          shadows: st.edgeIndex == 2
              ? null
              : const [Shadow(color: Colors.black, blurRadius: 3, offset: Offset(1, 1))],
        ),
        textAlign: TextAlign.center,
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + (st.positionIndex * 26)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    TvRemoteController.playerControlsVisible = _showControls;
    _pillOrder.clear();
    final ep = _ctrl.currentEpisode;
    final nextEp = _ctrl.nextEpisode;
    final baseTitle = toStrSafe(widget.item['title']);
    final epSub = (ep != null && ep.isEpisode)
        ? 'S${ep.season} • E${ep.episode} — ${_ctrl.episodeDisplayTitle(ep)}'
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _rootFocus,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: MouseRegion(
          onHover: (_) {
            if (!DeviceEnv.isDesktop) return;
            final now = DateTime.now().millisecondsSinceEpoch;
            if (!_showControls) {
              _lastHoverMs = now;
              setState(() => _showControls = true);
              _scheduleAutoHide();
            } else if (now - _lastHoverMs > 450) {
              _lastHoverMs = now;
              _scheduleAutoHide();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildVideoSurface(),
              if (!_ctrl.usesSystemHardwareControls && _ctrl.brightness < 0.99)
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withAlpha(((1.0 - _ctrl.brightness) * 200).round().clamp(0, 200)),
                  ),
                ),
              PlayerGestureLayer(
                locked: _locked,
                onSingleTap: _toggleControls,
                onDoubleTapSide: (isLeft) {
                  _ctrl.stepSeek(isLeft ? -10 : 10);
                  _flashSeek(isLeft);
                },
                onVerticalDragBegin: () => unawaited(_ctrl.syncDeviceControls()),
                onBrightnessDelta: (d) {
                  _ctrl.setBrightness(_ctrl.brightness + d);
                  _flashHud(brightness: true);
                },
                onVolumeDelta: (d) {
                  _ctrl.setVolume(_ctrl.volume + d);
                  _flashHud(volume: true);
                },
                onHorizontalScrubStart: () {
                  if (_ctrl.durNotifier.value.inSeconds <= 0) return;
                  setState(() {
                    _horizontalScrubbing = true;
                    _scrubStartPos = _ctrl.posNotifier.value;
                    _scrubTargetPos = _ctrl.posNotifier.value;
                  });
                },
                onHorizontalScrubDelta: (dx) {
                  if (!_horizontalScrubbing) return;
                  final w = max(1.0, MediaQuery.sizeOf(context).width);
                  final deltaSec = ((dx / w) * 180.0).round();
                  final maxSec = _ctrl.durNotifier.value.inSeconds;
                  final next = (_scrubTargetPos.inSeconds + deltaSec).clamp(0, maxSec);
                  setState(() => _scrubTargetPos = Duration(seconds: next));
                },
                onHorizontalScrubEnd: () {
                  if (!_horizontalScrubbing) return;
                  final target = _scrubTargetPos;
                  setState(() => _horizontalScrubbing = false);
                  _ctrl.seekTo(target);
                },
                onLongPress2xStart: () => _ctrl.setHold2x(true),
                onLongPress2xEnd: () => _ctrl.setHold2x(false),
              ),
              if (_ctrl.pendingResumeSeek != null)
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black87,
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFE50914)),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Resuming at ${fmtDuration(_ctrl.pendingResumeSeek!)}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (_ctrl.buffering)
                const IgnorePointer(
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.8, color: Color(0xFFE50914)),
                  ),
                ),
              if (_seekFeedbackText.isNotEmpty)
                IgnorePointer(
                  child: Align(
                    alignment: _seekFeedbackLeft ? const Alignment(-0.55, 0) : const Alignment(0.55, 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(170),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _seekFeedbackLeft ? Icons.fast_rewind_rounded : Icons.fast_forward_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(_seekFeedbackText, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_ctrl.isHold2x)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 18,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xDDE50914),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('2.0x Speed', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                      ),
                    ),
                  ),
                ),
              if (_horizontalScrubbing)
                IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xDD0D111B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${fmtDuration(_scrubTargetPos)} / ${fmtDuration(_ctrl.durNotifier.value)}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            () {
                              final d = _scrubTargetPos.inSeconds - _scrubStartPos.inSeconds;
                              return d >= 0 ? '+${d}s' : '${d}s';
                            }(),
                            style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_showBrightnessHud)
                _buildSideMeter(left: true, icon: Icons.wb_sunny_rounded, value: _ctrl.brightness, label: '${(_ctrl.brightness * 100).round()}%'),
              if (_showVolumeHud)
                _buildSideMeter(
                  left: false,
                  icon: _ctrl.volume <= 0.01 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  value: _ctrl.volume,
                  label: _ctrl.usesSystemHardwareControls
                      ? '${(_ctrl.volume * 100).round()}%'
                      : '${(_ctrl.volume * 100 * _ctrl.audioBoost).round()}%',
                ),
              ValueListenableBuilder<Duration>(
                valueListenable: _ctrl.posNotifier,
                builder: (_, pos, __) {
                  final durSec = _ctrl.durNotifier.value.inSeconds;
                  final remSec = durSec - pos.inSeconds;
                  PlayerChapterMarker? activeSkipChapter;
                  if (!_locked) {
                    for (final ch in _ctrl.chapters) {
                      if ((ch.label == 'Intro' || ch.label == 'Recap') && pos >= ch.start && pos < ch.end) {
                        activeSkipChapter = ch;
                        break;
                      }
                    }
                  }
                  final showNextCard = nextEp != null &&
                      !_locked &&
                      !_ctrl.nextEpDismissed &&
                      durSec > 30 &&
                      remSec > 0 &&
                      remSec <= 15;
                  if (activeSkipChapter == null && !showNextCard) return const SizedBox.shrink();
                  return Stack(
                    children: [
                      if (activeSkipChapter != null)
                        Positioned(
                          right: 24,
                          bottom: _showControls ? 116 : 36,
                          child: LiquidTap(
                            onTap: () => _ctrl.seekTo(activeSkipChapter!.end),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(
                                color: const Color(0xE6101522),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white54),
                              ),
                              child: Text(
                                'Skip ${activeSkipChapter.label}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                            ),
                          ),
                        ),
                      if (showNextCard && nextEp != null)
                        Positioned(
                          right: 22,
                          bottom: _showControls ? 120 : 28,
                          child: _buildNextEpisodeCard(nextEp, remSec),
                        ),
                    ],
                  );
                },
              ),
              IgnorePointer(
                ignoring: !_showControls,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  opacity: _showControls ? 1.0 : 0.0,
                  child: RepaintBoundary(
                    child: _locked
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 24),
                              child: LiquidTap(
                                onTap: () {
                                  setState(() => _locked = false);
                                  _scheduleAutoHide();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xDD0D111B),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.white38),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.lock_open_rounded, size: 18),
                                      SizedBox(width: 8),
                                      Text('Unlock Controls', style: TextStyle(fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              PlayerTopBar(
                                title: baseTitle,
                                episodeSubtitle: epSub,
                                qualityLabel: _ctrl.currentVariant?.qualityLabel ?? '',
                                hdrTag: _ctrl.detectedHdrTag,
                                backFocusNode: _backFocus,
                                onBack: () {
                                  _ctrl.persistProgressNow();
                                  Navigator.pop(context);
                                },
                                onLock: () => setState(() => _locked = true),
                                onOpenSettings: _ctrl.currentEpisode != null ? _openQualityPanel : _openAudioPanel,
                              ),
                              CenterControls(
                                isPlaying: _ctrl.playing,
                                isBuffering: _ctrl.buffering,
                                rewindFocusNode: _rewFocus,
                                playPauseFocusNode: _playPauseFocus,
                                forwardFocusNode: _fwdFocus,
                                onRewind10: () {
                                  _ctrl.stepSeek(-10);
                                  _flashSeek(true);
                                  _scheduleAutoHide();
                                },
                                onTogglePlayPause: () {
                                  _ctrl.togglePlayPause();
                                  _scheduleAutoHide();
                                },
                                onForward10: () {
                                  _ctrl.stepSeek(10);
                                  _flashSeek(false);
                                  _scheduleAutoHide();
                                },
                              ),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [Color(0xE6000000), Color(0x77000000), Colors.transparent],
                                  ),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  18,
                                  16,
                                  MediaQuery.paddingOf(context).bottom + 12,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PlayerSeekBar(
                                      posListenable: _ctrl.posNotifier,
                                      bufListenable: _ctrl.bufNotifier,
                                      durListenable: _ctrl.durNotifier,
                                      chapters: _ctrl.chapters,
                                      onScrubStart: () => _hideTimer?.cancel(),
                                      onScrubUpdate: (_) => _scheduleAutoHide(),
                                      onScrubEnd: (target) {
                                        _ctrl.seekTo(target);
                                        _scheduleAutoHide();
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    BottomControlsBar(
                                      qualityLabel: _ctrl.autoQualitySelected
                                          ? 'Auto (${_ctrl.currentVariant?.qualityLabel ?? "HD"})'
                                          : (_ctrl.currentVariant?.qualityLabel ?? 'Quality'),
                                      showQuality: widget.offlineFilePath == null &&
                                          _ctrl.currentEpisode != null &&
                                          _ctrl.currentEpisode!.variants.isNotEmpty,
                                      speed: _ctrl.rate,
                                      videoFit: _ctrl.videoFit,
                                      isLandscape: _ctrl.isLandscape,
                                      showEpisodes: _ctrl.isEpisodicContent,
                                      showNextEpisode: nextEp != null,
                                      pillFocusFor: _pillFocusFor,
                                      onSpeed: _openSpeedPanel,
                                      onQuality: _openQualityPanel,
                                      onAudio: _openAudioPanel,
                                      onSubtitles: _openSubtitlePanel,
                                      onCycleFit: () {
                                        _ctrl.cycleVideoFit();
                                        _scheduleAutoHide();
                                      },
                                      onToggleOrientationOrFullscreen: () {
                                        unawaited(_ctrl.toggleOrientationOrFullscreen());
                                        _scheduleAutoHide();
                                      },
                                      onEpisodes: _openEpisodesSheet,
                                      onNextEpisode: _ctrl.playNextEpisode,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSideMeter({
    required bool left,
    required IconData icon,
    required double value,
    required String label,
  }) {
    return Positioned(
      left: left ? 28 : null,
      right: left ? null : 28,
      top: 0,
      bottom: 0,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xCC0D111B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19, color: Colors.white),
                const SizedBox(height: 10),
                SizedBox(
                  width: 5,
                  height: 104,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: LinearProgressIndicator(
                        value: value.clamp(0.0, 1.0),
                        backgroundColor: Colors.white24,
                        color: const Color(0xFFE50914),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNextEpisodeCard(EpisodeGroup nextEp, int remSec) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xEE0D111B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CineImage(
                  url: _ctrl.episodeThumbUrl(nextEp),
                  width: 92,
                  height: 52,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UP NEXT IN ${remSec}s',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFFE50914)),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'S${nextEp.season} E${nextEp.episode} • ${_ctrl.episodeDisplayTitle(nextEp)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: LiquidTap(
                  onTap: _ctrl.playNextEpisode,
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow_rounded, color: Colors.black, size: 19),
                        SizedBox(width: 4),
                        Text('Play Now', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              LiquidTap(
                onTap: _ctrl.dismissNextEpisodePrompt,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text('Cancel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
