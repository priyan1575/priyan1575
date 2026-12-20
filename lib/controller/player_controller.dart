import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../main.dart';

class PlayerTrackItem {
  final String id;
  final String title;
  final String language;
  const PlayerTrackItem({
    required this.id,
    required this.title,
    this.language = '',
  });
}

class PlayerChapterMarker {
  final String label;
  final Duration start;
  final Duration end;
  const PlayerChapterMarker({
    required this.label,
    required this.start,
    required this.end,
  });
}

class SubtitleStyleState {
  final double fontSize;
  final int colorIndex;
  final int bgOpacityIndex;
  final int edgeIndex;
  final int positionIndex;

  const SubtitleStyleState({
    this.fontSize = 24.0,
    this.colorIndex = 0,
    this.bgOpacityIndex = 1,
    this.edgeIndex = 0,
    this.positionIndex = 0,
  });

  static const List<Color> palette = [
    Colors.white,
    Color(0xFFFACC15),
    Color(0xFF38BDF8),
    Color(0xFF4ADE80),
  ];

  static const List<int> paletteHex = [
    0xFFFFFFFF,
    0xFFFACC15,
    0xFF38BDF8,
    0xFF4ADE80,
  ];

  static const List<int> bgAlphaHex = [
    0x00000000,
    0x78000000,
    0xCC000000,
  ];

  static const List<int> androidEdgeTypes = [1, 2, 0];
  static const List<double> bottomFractions = [0.06, 0.12, 0.20];

  Color get textColor => palette[colorIndex.clamp(0, palette.length - 1)];
  int get textColorHex => paletteHex[colorIndex.clamp(0, paletteHex.length - 1)];
  Color get bgColor => Color(bgAlphaHex[bgOpacityIndex.clamp(0, bgAlphaHex.length - 1)]);
  int get bgColorHex => bgAlphaHex[bgOpacityIndex.clamp(0, bgAlphaHex.length - 1)];
  int get androidEdgeType => androidEdgeTypes[edgeIndex.clamp(0, androidEdgeTypes.length - 1)];
  double get bottomFraction => bottomFractions[positionIndex.clamp(0, bottomFractions.length - 1)];

  SubtitleStyleState copyWith({
    double? fontSize,
    int? colorIndex,
    int? bgOpacityIndex,
    int? edgeIndex,
    int? positionIndex,
  }) {
    return SubtitleStyleState(
      fontSize: fontSize ?? this.fontSize,
      colorIndex: colorIndex ?? this.colorIndex,
      bgOpacityIndex: bgOpacityIndex ?? this.bgOpacityIndex,
      edgeIndex: edgeIndex ?? this.edgeIndex,
      positionIndex: positionIndex ?? this.positionIndex,
    );
  }
}

class CinePlayerController extends ChangeNotifier {
  static const MethodChannel _probeChannel = MethodChannel('cinevault/media3_probe');

  final Map<String, dynamic> item;
  final int serverSeasonIndex;
  final Duration? initialSeekPosition;
  final Map<int, EpisodeMeta> episodeMeta;
  final List<String> relays;
  final String deviceId;
  final String userName;
  final String phoneModel;
  final String? offlineFilePath;

  CinePlayerController({
    required this.item,
    required List<EpisodeGroup> episodes,
    required int startEpisodeIndex,
    int? startVariantIndex,
    this.serverSeasonIndex = 0,
    this.initialSeekPosition,
    this.episodeMeta = const <int, EpisodeMeta>{},
    required String token,
    required this.relays,
    required this.deviceId,
    required this.userName,
    this.phoneModel = 'Android',
    this.offlineFilePath,
  })  : _episodes = List<EpisodeGroup>.from(episodes),
        _activeToken = token,
        _epIdx = startEpisodeIndex {
    if (_episodes.isNotEmpty && _epIdx < _episodes.length) {
      _varIdx = startVariantIndex ?? _episodes[_epIdx].defaultVariantIndex;
      _autoQualitySelected = startVariantIndex == null;
    } else {
      _varIdx = startVariantIndex ?? 0;
    }
    if (initialSeekPosition != null && initialSeekPosition!.inSeconds > 2) {
      _lastGoodPosSec = initialSeekPosition!.inSeconds;
    }
    chapters = _parseRealChapters(item);
  }

  final ValueNotifier<Duration> posNotifier = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> bufNotifier = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> durNotifier = ValueNotifier<Duration>(Duration.zero);

  Player? _player;
  VideoController? _videoController;
  bool _mediaKitReady = false;
  bool _engineChecked = false;
  bool _useNativeMedia3 = false;
  bool _nativeViewReady = false;
  bool _fallingBackToMediaKit = false;
  MethodChannel? _nativeChannel;
  Timer? _nativeInitTimeout;
  Widget? _cachedNativeSurface;
  Directory? _mpvCacheDir;

  List<PlayerTrackItem> _audioTracks = const [];
  List<PlayerTrackItem> _subtitleTracks = const [PlayerTrackItem(id: 'no', title: 'Off')];
  String _selectedAudioId = '';
  String _selectedSubId = 'no';
  String _lastOpenedUrl = '';
  Map<String, String> _lastOpenedHeaders = const {};

  List<EpisodeGroup> _episodes;
  String _activeToken;
  String _activeMirrorKey = '';
  final Set<String> _failedMirrorKeys = {};
  bool _isFailingOver = false;
  bool _noMoreMirrors = false;
  bool _tried1080Stepdown = false;
  Timer? _stallWatchdogTimer;
  Duration _lastProgressPos = Duration.zero;
  int _nextEpDiskPreloadedIdx = -1;

  int _epIdx = 0;
  int _varIdx = 0;
  bool _autoQualitySelected = true;
  bool _playing = true;
  bool _buffering = true;
  double _rate = 1.0;
  bool _isHold2x = false;
  BoxFit _videoFit = BoxFit.contain;
  bool _isLandscape = true;
  double _brightness = 1.0;
  double _volume = 1.0;
  double _audioBoost = 1.0;
  double _audioDelay = 0.0;
  SubtitleStyleState _subStyle = const SubtitleStyleState();
  String _detectedHdrTag = '';
  String _routeBadge = 'STARTING...';
  bool _nextEpDismissed = false;
  bool _disposed = false;

  Duration? _pendingSeek;
  bool _seekApplied = false;
  bool _openingMedia = false;
  int _lastGoodPosSec = 0;
  int _openGen = 0;
  Timer? _progressSaveTimer;
  Timer? _stepSeekTimer;
  int? _pendingStepSeekSec;
  int _lastVolSendMs = 0;

  late final List<PlayerChapterMarker> chapters;

  bool get engineChecked => _engineChecked;
  bool get useNativeMedia3 => _useNativeMedia3;
  Widget? get cachedNativeSurface => _cachedNativeSurface;
  VideoController? get mediaKitController => _videoController;
  List<EpisodeGroup> get episodes => _episodes;
  int get epIdx => _epIdx;
  int get varIdx => _varIdx;
  bool get autoQualitySelected => _autoQualitySelected;
  bool get playing => _playing;
  bool get buffering => _buffering;
  double get rate => _rate;
  bool get isHold2x => _isHold2x;
  BoxFit get videoFit => _videoFit;
  bool get isLandscape => _isLandscape;
  double get brightness => _brightness;
  double get volume => _volume;
  double get audioBoost => _audioBoost;
  double get audioDelay => _audioDelay;
  SubtitleStyleState get subStyle => _subStyle;
  String get detectedHdrTag => _detectedHdrTag;
  String get routeBadge => _routeBadge;
  bool get nextEpDismissed => _nextEpDismissed;
  Duration? get pendingResumeSeek => (_pendingSeek != null && !_seekApplied) ? _pendingSeek : null;
  List<PlayerTrackItem> get audioTracks => _audioTracks;
  List<PlayerTrackItem> get subtitleTracks => _subtitleTracks;
  String get selectedAudioId => _selectedAudioId;
  String get selectedSubId => _selectedSubId;

  bool get isEpisodicContent =>
      offlineFilePath == null &&
      _episodes.length > 1 &&
      (_currentEpisode?.isEpisode ?? false);

  EpisodeGroup? get _currentEpisode =>
      (_episodes.isNotEmpty && _epIdx < _episodes.length) ? _episodes[_epIdx] : null;
  EpisodeGroup? get currentEpisode => _currentEpisode;

  EpisodeGroup? get nextEpisode =>
      (offlineFilePath == null && _epIdx + 1 < _episodes.length && (_currentEpisode?.isEpisode ?? false))
          ? _episodes[_epIdx + 1]
          : null;

  QualityVariant? get currentVariant {
    final ep = _currentEpisode;
    if (ep == null || ep.variants.isEmpty) return null;
    return ep.variants[_varIdx.clamp(0, ep.variants.length - 1).toInt()];
  }

  String episodeDisplayTitle(EpisodeGroup ep) {
    final m = episodeMeta[ep.episode];
    if (m != null && m.name.isNotEmpty) return m.name;
    return ep.title;
  }

  String episodeThumbUrl(EpisodeGroup ep) {
    final m = episodeMeta[ep.episode];
    if (m != null && m.stillUrl.isNotEmpty) return m.stillUrl;
    final bd = toStrSafe(item['backdrop']);
    return bd.isNotEmpty ? bd : toStrSafe(item['poster']);
  }

  String get _fitKey => _videoFit == BoxFit.contain
      ? 'contain'
      : (_videoFit == BoxFit.cover ? 'cover' : 'fill');

  static List<PlayerChapterMarker> _parseRealChapters(Map<String, dynamic> item) {
    final out = <PlayerChapterMarker>[];
    void tryAdd(String label, dynamic startRaw, dynamic endRaw) {
      final s = toIntSafe(startRaw, -1);
      final e = toIntSafe(endRaw, -1);
      if (s >= 0 && e > s) {
        out.add(PlayerChapterMarker(
          label: label,
          start: Duration(seconds: s),
          end: Duration(seconds: e),
        ));
      }
    }

    tryAdd('Recap', item['recap_start'], item['recap_end']);
    tryAdd('Intro', item['intro_start'] ?? (item['intro_end'] != null ? 0 : -1), item['intro_end']);
    tryAdd('Credits', item['credits_start'], item['credits_end']);
    if (item['chapters'] is List) {
      for (final c in toMapListSafe(item['chapters'])) {
        final lbl = toStrSafe(c['label'] ?? c['title']);
        if (lbl.isNotEmpty) tryAdd(lbl, c['start'], c['end']);
      }
    }
    return out;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> init() async {
    _hydrateMirrorKey();
    if ((Platform.isAndroid || Platform.isIOS) && !DeviceEnv.isTv) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      _isLandscape = true;
    }
    if (Platform.isAndroid && !DeviceEnv.isTv) {
      unawaited(FlutterDisplayMode.setHighRefreshRate().catchError((_) {}));
    }
    await _bootstrapEngine();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 2), (_) => persistProgressNow());
  }

  Future<void> _bootstrapEngine() async {
    try {
      final p = await SharedPreferences.getInstance();
      _audioBoost = p.getDouble('audio_boost_mult') ?? 1.0;
      _subStyle = SubtitleStyleState(
        fontSize: (p.getDouble('sub_font_size') ?? 24.0).clamp(16.0, 38.0),
        colorIndex: (p.getInt('sub_color_idx') ?? 0).clamp(0, 3),
        bgOpacityIndex: (p.getInt('sub_bg_idx') ?? 1).clamp(0, 2),
        edgeIndex: (p.getInt('sub_edge_idx') ?? 0).clamp(0, 2),
        positionIndex: (p.getInt('sub_pos_idx') ?? 0).clamp(0, 2),
      );
      _notify();
    } catch (_) {}

    bool media3Available = false;
    if (Platform.isAndroid) {
      try {
        final ok = await _probeChannel
            .invokeMethod<bool>('isAvailable')
            .timeout(const Duration(milliseconds: 500));
        media3Available = ok == true;
      } catch (_) {
        media3Available = false;
      }
    }
    if (_disposed) return;

    if (media3Available) {
      _cachedNativeSurface = RepaintBoundary(
        child: PlatformViewLink(
          viewType: 'cinevault/media3_view',
          surfaceFactory: (context, controller) {
            return AndroidViewSurface(
              controller: controller as AndroidViewController,
              gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
              hitTestBehavior: PlatformViewHitTestBehavior.transparent,
            );
          },
          onCreatePlatformView: (params) {
            return PlatformViewsService.initExpensiveAndroidView(
              id: params.id,
              viewType: 'cinevault/media3_view',
              layoutDirection: TextDirection.ltr,
              creationParams: const <String, dynamic>{},
              creationParamsCodec: const StandardMessageCodec(),
              onFocus: () => params.onFocusChanged(true),
            )
              ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
              ..addOnPlatformViewCreatedListener(_onNativeViewCreated)
              ..create();
          },
        ),
      );
      _useNativeMedia3 = true;
      _engineChecked = true;
      _notify();

      _nativeInitTimeout?.cancel();
      _nativeInitTimeout = Timer(Duration(milliseconds: DeviceEnv.isTv ? 2500 : 4000), () {
        if (!_disposed && _useNativeMedia3 && !_nativeViewReady) {
          _fallbackToMediaKit();
        }
      });
    } else {
      _useNativeMedia3 = false;
      _engineChecked = true;
      _notify();
      await _ensureMediaKitInitialized();
      if (_disposed) return;
      if (offlineFilePath != null) {
        await _openOfflineInMediaKit(resumeAt: initialSeekPosition);
      } else {
        await openEpisode(
          _epIdx,
          variantIdx: _varIdx,
          resumeAt: initialSeekPosition,
          tryResumeSaved: initialSeekPosition == null,
        );
      }
    }
  }

  void _onNativeViewCreated(int viewId) {
    if (_disposed || !_useNativeMedia3) return;
    _nativeInitTimeout?.cancel();
    _nativeChannel?.setMethodCallHandler(null);
    _nativeChannel = MethodChannel('cinevault/media3_view_$viewId');
    _nativeChannel!.setMethodCallHandler(_handleNativeCall);
    _nativeViewReady = true;

    if (offlineFilePath != null) {
      unawaited(_openOfflineInMedia3(resumeAt: initialSeekPosition));
    } else {
      unawaited(openEpisode(
        _epIdx,
        variantIdx: _varIdx,
        resumeAt: initialSeekPosition,
        tryResumeSaved: initialSeekPosition == null,
      ));
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (_disposed || !_useNativeMedia3) return null;
    switch (call.method) {
      case 'onState':
        final args = toMapSafe(call.arguments);
        final posMs = toIntSafe(args['posMs'], 0);
        final bufMs = toIntSafe(args['bufferedMs'], posMs);
        final durMs = toIntSafe(args['durMs'], 0);
        final isPlaying = args['playing'] == true;
        final isBuffering = args['buffering'] == true;
        final hdrTag = toStrSafe(args['hdrTag']);

        final newPos = Duration(milliseconds: posMs);
        final newBuf = Duration(milliseconds: bufMs);
        final newDur = Duration(milliseconds: durMs);

        if ((newPos - _lastProgressPos).inMilliseconds.abs() > 350) {
          _lastProgressPos = newPos;
          _stallWatchdogTimer?.cancel();
        }

        bool pendingCleared = false;
        if (_pendingSeek != null && !_seekApplied) {
          final targetMs = _pendingSeek!.inMilliseconds;
          if (durMs > 0 && ((posMs - targetMs).abs() <= 15000 || (!isBuffering && posMs > 500))) {
            _pendingSeek = null;
            _seekApplied = true;
            pendingCleared = true;
          }
        }
        final waitingForResume = _pendingSeek != null &&
            !_seekApplied &&
            (posMs - _pendingSeek!.inMilliseconds).abs() > 15000;

        if (!waitingForResume && newPos.inSeconds > 0) {
          _lastGoodPosSec = newPos.inSeconds;
        }
        if (durMs > 0) durNotifier.value = newDur;
        if (!waitingForResume) {
          posNotifier.value = newPos;
          bufNotifier.value = newBuf;
        }

        _maybePreloadNextEpisode(posMs, bufMs, isPlaying, isBuffering);

        final prevPlaying = _playing;
        if (pendingCleared || isPlaying != _playing || isBuffering != _buffering || hdrTag != _detectedHdrTag) {
          _playing = isPlaying;
          _buffering = isBuffering;
          _detectedHdrTag = hdrTag;
          _notify();
        }
        if (!isPlaying && prevPlaying) {
          _stallWatchdogTimer?.cancel();
          persistProgressNow();
        }
        if (isBuffering) {
          _armStallWatchdog();
        } else {
          _stallWatchdogTimer?.cancel();
        }
        return null;

      case 'onTracks':
        final args = toMapSafe(call.arguments);
        _audioTracks = toMapListSafe(args['audio'])
            .map((m) => PlayerTrackItem(
                  id: toStrSafe(m['id']),
                  title: toStrSafe(m['title']),
                  language: toStrSafe(m['language']),
                ))
            .toList();
        _subtitleTracks = toMapListSafe(args['subtitle'])
            .map((m) => PlayerTrackItem(
                  id: toStrSafe(m['id']),
                  title: toStrSafe(m['title']),
                  language: toStrSafe(m['language']),
                ))
            .toList();
        _selectedAudioId = toStrSafe(args['selectedAudioId']);
        _selectedSubId = toStrSafe(args['selectedSubtitleId'], 'no');
        final hdrTag = toStrSafe(args['hdrTag']);
        if (hdrTag != _detectedHdrTag) _detectedHdrTag = hdrTag;
        _notify();

        if (args['unsupportedVideo'] == true || args['unsupportedAudio'] == true) {
          unawaited(_fallbackToMediaKit());
        }
        return null;

      case 'onCompleted':
        _handlePlaybackCompleted();
        return null;

      case 'onError':
        final args = toMapSafe(call.arguments);
        final isNetwork = args['isNetwork'] == true;
        final errCode = toIntSafe(args['code'], 0);
        if (HybridEngine.lastDiag.isEmpty && errCode > 0) {
          HybridEngine.lastDiag = 'M3_$errCode';
        }
        if (isNetwork && _nativeChannel != null && !_lastOpenedUrl.contains('/bz/')) {
          final curUrl = currentVariant?.directUrl ?? '';
          if (HybridEngine.isBuzzheavierUrl(curUrl)) {
            final bzId = HybridEngine.extractBuzzId(curUrl);
            if (bzId.isNotEmpty) {
              final relayUrl = '$WORKER_URL/bz/${Uri.encodeComponent(bzId)}';
              final relayHeaders = <String, String>{'User-Agent': HybridEngine.userAgent};
              final startMs = (_pendingSeek != null && !_seekApplied)
                  ? _pendingSeek!.inMilliseconds
                  : (posNotifier.value.inSeconds > 2 ? posNotifier.value.inMilliseconds : _lastGoodPosSec * 1000);
              _lastOpenedUrl = relayUrl;
              _lastOpenedHeaders = relayHeaders;
              _buffering = true;
              _routeBadge = '${currentVariant?.qualityLabel ?? "HD"} • BUZZ RELAY';
              _notify();
              unawaited(_openNativeChannel(
                url: relayUrl,
                cacheKey: curUrl,
                headers: relayHeaders,
                startMs: startMs,
                sniSplit: false,
              ));
              _armStallWatchdog();
              return null;
            }
          }
        }
        if (isNetwork && offlineFilePath == null && !_isFailingOver && !_noMoreMirrors) {
          unawaited(_triggerSilentFailover());
        } else if (!isNetwork) {
          unawaited(_fallbackToMediaKit());
        }
        return null;
    }
    return null;
  }

  Future<void> _openNativeChannel({
    required String url,
    required String cacheKey,
    required Map<String, String> headers,
    required int startMs,
    required bool sniSplit,
  }) async {
    await _nativeChannel?.invokeMethod<void>('open', {
      'url': url,
      'cacheKey': cacheKey,
      'headers': headers,
      'startMs': startMs,
      'rate': _isHold2x ? 2.0 : _rate,
      'volume': (_volume * 100.0 * _audioBoost).clamp(0.0, 200.0).round(),
      'fit': _fitKey,
      'subSize': _subStyle.fontSize,
      'subColor': _subStyle.textColorHex,
      'sniSplit': sniSplit,
    });
    applySubtitleStyle(_subStyle, persist: false);
  }

  void _maybePreloadNextEpisode(int posMs, int bufMs, bool isPlaying, bool isBuffering) {
    if (DeviceEnv.isTv || isBuffering || !isPlaying || (bufMs - posMs) < 25000) return;
    if (offlineFilePath != null || _epIdx + 1 >= _episodes.length || _nextEpDiskPreloadedIdx == _epIdx + 1) {
      return;
    }
    _nextEpDiskPreloadedIdx = _epIdx + 1;
    final nextEp = _episodes[_epIdx + 1];
    if (nextEp.variants.isEmpty) return;
    final curQ = currentVariant?.qualityLabel;
    int nextVIdx = nextEp.defaultVariantIndex;
    if (curQ != null) {
      final qm = nextEp.variants.indexWhere((v) => v.qualityLabel == curQ);
      if (qm != -1) nextVIdx = qm;
    }
    final nextVar = nextEp.variants[nextVIdx.clamp(0, nextEp.variants.length - 1).toInt()];
    if (nextVar.directUrl.isEmpty) return;
    unawaited(() async {
      final t = await ResolvePreloadCache.instance.warmOrPickTarget(nextVar.directUrl, _activeToken, relays);
      if (t.url.isNotEmpty && !_disposed && !_buffering) {
        await NativeMediaPreloader.preloadStream(
          url: t.url,
          headers: t.headers,
          cacheKey: nextVar.directUrl,
          fileSize: nextVar.sizeBytes,
          headBytes: 4 * 1024 * 1024,
          sniSplit: t.sniSplit,
        );
      }
    }());
  }

  void togglePlayPause() {
    final nextPlaying = !_playing;
    _playing = nextPlaying;
    _notify();
    if (!nextPlaying) persistProgressNow();
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>(nextPlaying ? 'play' : 'pause').catchError((_) {});
    } else {
      _player?.playOrPause();
    }
  }

  void seekTo(Duration target) {
    final maxDur = durNotifier.value;
    final clamped = maxDur.inMilliseconds > 0
        ? Duration(milliseconds: target.inMilliseconds.clamp(0, maxDur.inMilliseconds))
        : (target.isNegative ? Duration.zero : target);
    _pendingSeek = null;
    _seekApplied = true;
    _lastGoodPosSec = clamped.inSeconds;
    posNotifier.value = clamped;
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>('seek', {'posMs': clamped.inMilliseconds}).catchError((_) {});
    } else {
      _player?.seek(clamped);
    }
    persistProgressNow(overridePos: clamped);
  }

  Duration stepSeek(int deltaSec, {bool batchForTv = false}) {
    _stallWatchdogTimer?.cancel();
    _pendingSeek = null;
    _seekApplied = true;
    final maxSec = max(1, durNotifier.value.inSeconds);
    final baseSec = _pendingStepSeekSec ?? posNotifier.value.inSeconds;
    final nextSec = (baseSec + deltaSec).clamp(0, maxSec).toInt();
    final nextDur = Duration(seconds: nextSec);
    posNotifier.value = nextDur;
    _lastGoodPosSec = nextSec;

    if (batchForTv) {
      _pendingStepSeekSec = nextSec;
      _stepSeekTimer?.cancel();
      _stepSeekTimer = Timer(Duration(milliseconds: DeviceEnv.isTv ? 260 : 120), () {
        final commit = _pendingStepSeekSec;
        _pendingStepSeekSec = null;
        if (!_disposed && commit != null) {
          seekTo(Duration(seconds: commit));
        }
      });
    } else {
      seekTo(nextDur);
    }
    return nextDur;
  }

  void setSpeed(double nextRate) {
    _rate = nextRate.clamp(0.25, 2.0);
    _notify();
    _applyPlaybackRate(_isHold2x ? 2.0 : _rate);
  }

  void setHold2x(bool active) {
    if (_isHold2x == active) return;
    _isHold2x = active;
    _notify();
    _applyPlaybackRate(_isHold2x ? 2.0 : _rate);
  }

  void _applyPlaybackRate(double r) {
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>('setRate', {'rate': r}).catchError((_) {});
    } else {
      _player?.setRate(r);
    }
  }

  void setBrightness(double next) {
    _brightness = next.clamp(0.15, 1.0);
    _notify();
  }

  void setVolume(double next) {
    _volume = next.clamp(0.0, 1.0);
    _applyBoostedVolume();
    _notify();
  }

  Future<void> setAudioBoost(double nextMult) async {
    _audioBoost = nextMult.clamp(1.0, 2.0);
    _applyBoostedVolume();
    _notify();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('audio_boost_mult', _audioBoost);
  }

  void _applyBoostedVolume() {
    final rawPct = (_volume * 100.0 * _audioBoost).clamp(0.0, 200.0).toDouble();
    if (_useNativeMedia3) {
      final normVol = (_volume * min(1.35, _audioBoost)).clamp(0.0, 1.0).toDouble();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - _lastVolSendMs < 40) return;
      _lastVolSendMs = nowMs;
      _nativeChannel?.invokeMethod<void>('setVolume', {'volume': (normVol * 100.0).round()}).catchError((_) {});
    } else {
      _player?.setVolume(rawPct);
    }
  }

  Future<void> setAudioDelay(double nextDelay) async {
    _audioDelay = (nextDelay.clamp(-2.0, 2.0) * 10).round() / 10.0;
    _notify();
    if (!_useNativeMedia3) {
      await _setMpvProp('audio-delay', _audioDelay.toStringAsFixed(2));
    }
  }

  void selectAudioTrack(String trackId) {
    _selectedAudioId = trackId;
    _notify();
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>('setAudioTrack', {'id': trackId}).catchError((_) {});
    } else {
      final p = _player;
      if (p == null) return;
      final match = p.state.tracks.audio.where((t) => t.id == trackId);
      if (match.isNotEmpty) p.setAudioTrack(match.first);
    }
  }

  void selectSubtitleTrack(String trackId) {
    _selectedSubId = trackId;
    _notify();
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>('setSubtitleTrack', {'id': trackId}).catchError((_) {});
    } else {
      final p = _player;
      if (p == null) return;
      if (trackId == 'no') {
        p.setSubtitleTrack(SubtitleTrack.no());
      } else {
        final match = p.state.tracks.subtitle.where((t) => t.id == trackId);
        if (match.isNotEmpty) p.setSubtitleTrack(match.first);
      }
    }
  }

  Future<void> applySubtitleStyle(SubtitleStyleState next, {bool persist = true}) async {
    _subStyle = next;
    _notify();
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>('setSubStyle', {
        'size': next.fontSize,
        'color': next.textColorHex,
        'bgColor': next.bgColorHex,
        'edgeType': next.androidEdgeType,
        'bottomFraction': next.bottomFraction,
      }).catchError((_) {});
    }
    if (persist) {
      final p = await SharedPreferences.getInstance();
      await p.setDouble('sub_font_size', next.fontSize);
      await p.setInt('sub_color_idx', next.colorIndex);
      await p.setInt('sub_bg_idx', next.bgOpacityIndex);
      await p.setInt('sub_edge_idx', next.edgeIndex);
      await p.setInt('sub_pos_idx', next.positionIndex);
    }
  }

  void selectQualityVariant({required int variantIndex, required bool isAuto}) {
    final ep = _currentEpisode;
    if (ep == null || ep.variants.isEmpty) return;
    final targetIdx = isAuto ? ep.defaultVariantIndex : variantIndex.clamp(0, ep.variants.length - 1);
    _autoQualitySelected = isAuto;
    if (targetIdx == _varIdx) {
      _notify();
      return;
    }
    final liveSec = posNotifier.value.inSeconds > 2 ? posNotifier.value.inSeconds : _lastGoodPosSec;
    final resumePos = liveSec > 2 ? Duration(seconds: liveSec) : null;
    if (resumePos != null) {
      persistProgressNow(overridePos: resumePos, overrideVarIdx: targetIdx);
    }
    unawaited(openEpisode(_epIdx, variantIdx: targetIdx, resumeAt: resumePos));
  }

  void cycleVideoFit() {
    _videoFit = _videoFit == BoxFit.contain
        ? BoxFit.cover
        : (_videoFit == BoxFit.cover ? BoxFit.fill : BoxFit.contain);
    _notify();
    if (_useNativeMedia3) {
      _nativeChannel?.invokeMethod<void>('setFit', {'fit': _fitKey}).catchError((_) {});
    } else if (Platform.isWindows && _player != null) {
      unawaited(_setMpvProp('keepaspect', _videoFit == BoxFit.fill ? 'no' : 'yes'));
      unawaited(_setMpvProp('panscan', _videoFit == BoxFit.cover ? '1.0' : '0.0'));
    }
  }

  Future<void> toggleOrientationOrFullscreen() async {
    if (DeviceEnv.isDesktop) {
      await DesktopWindowBridge.toggleFullscreen();
      _notify();
      return;
    }
    if ((Platform.isAndroid || Platform.isIOS) && !DeviceEnv.isTv) {
      _isLandscape = !_isLandscape;
      await SystemChrome.setPreferredOrientations(
        _isLandscape
            ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
            : const [DeviceOrientation.portraitUp],
      );
      _notify();
    }
  }

  void dismissNextEpisodePrompt() {
    _nextEpDismissed = true;
    _notify();
  }

  void playNextEpisode() {
    if (_epIdx + 1 < _episodes.length) {
      unawaited(openEpisode(_epIdx + 1, keepQualityLabel: currentVariant?.qualityLabel));
    }
  }

  Future<void> openEpisode(
    int epIndex, {
    int? variantIdx,
    String? keepQualityLabel,
    Duration? resumeAt,
    bool tryResumeSaved = false,
    bool forceFreshRoute = false,
  }) async {
    if (_episodes.isEmpty) return;
    _stallWatchdogTimer?.cancel();
    final safeEpIdx = epIndex.clamp(0, _episodes.length - 1);
    final ep = _episodes[safeEpIdx];
    int chosenVar = variantIdx ?? ep.defaultVariantIndex;
    if (keepQualityLabel != null) {
      final match = ep.variants.indexWhere((v) => v.qualityLabel == keepQualityLabel);
      if (match != -1) chosenVar = match;
    }
    chosenVar = chosenVar.clamp(0, max(0, ep.variants.length - 1));

    Duration? targetResume = resumeAt;
    if (targetResume == null && tryResumeSaved) {
      final itemId = toStrSafe(item['id']);
      if (ep.isEpisode) {
        final epMap = await EpisodeProgressStore.loadAll();
        final epEntry = epMap[EpisodeProgressStore.epKey(itemId, ep.season, ep.episode)];
        if (epEntry != null && epEntry['watched'] != true) {
          final p = toIntSafe(epEntry['pos'], 0);
          if (p > 3) targetResume = Duration(seconds: p);
        }
      }
      if (targetResume == null) {
        final found = await ContinueWatchingStore.findById(itemId);
        if (found != null) {
          final savedEp = toIntSafe(found['episode'], 0);
          final savedPos = toIntSafe(found['pos'], 0);
          if (savedPos > 3 && (savedEp == 0 || savedEp == ep.episode)) {
            targetResume = Duration(seconds: savedPos);
          }
        }
      }
    }

    _openingMedia = true;
    final myGen = ++_openGen;
    _pendingSeek = (targetResume != null && targetResume.inSeconds > 2) ? targetResume : null;
    _seekApplied = _pendingSeek == null;
    _lastGoodPosSec = _pendingSeek?.inSeconds ?? 0;
    _detectedHdrTag = '';
    durNotifier.value = Duration.zero;
    posNotifier.value = _pendingSeek ?? Duration.zero;
    bufNotifier.value = _pendingSeek ?? Duration.zero;
    _nextEpDiskPreloadedIdx = -1;
    unawaited(NativeMediaPreloader.cancelPreload());

    if (!forceFreshRoute) {
      HybridEngine.lastDiag = '';
      _tried1080Stepdown = false;
    }
    _epIdx = safeEpIdx;
    _varIdx = chosenVar;
    _nextEpDismissed = false;
    _routeBadge = 'CONNECTING...';
    _buffering = true;
    _playing = true;
    _notify();

    try {
      if (_useNativeMedia3) {
        await _nativeChannel?.invokeMethod<void>('stop');
      } else {
        await _player?.stop();
      }
    } catch (_) {}
    if (_disposed || myGen != _openGen) return;

    final variant = ep.variants[chosenVar];
    final target = await ResolvePreloadCache.instance.warmOrPickTarget(
      variant.directUrl,
      _activeToken,
      relays,
      forceFresh: forceFreshRoute,
    );
    if (_disposed || myGen != _openGen) return;

    if (target.url.isEmpty) {
      _openingMedia = false;
      unawaited(_triggerSilentFailover());
      return;
    }

    _lastOpenedUrl = target.url;
    _lastOpenedHeaders = target.headers;
    _routeBadge = '${variant.qualityLabel} • ${target.modeLabel}';
    _notify();

    unawaited(postViewerActivity(
      deviceId: deviceId,
      userName: userName,
      deviceModel: phoneModel,
      event: 'play',
      title: ep.isEpisode
          ? '${toStrSafe(item['title'])} S${ep.season}E${ep.episode}'
          : toStrSafe(item['title']),
      quality: variant.qualityLabel,
    ));

    if (_useNativeMedia3 && _nativeChannel != null) {
      _openingMedia = false;
      try {
        await _openNativeChannel(
          url: target.url,
          cacheKey: variant.directUrl,
          headers: target.headers,
          startMs: _pendingSeek?.inMilliseconds ?? 0,
          sniSplit: target.sniSplit,
        );
        _armStallWatchdog();
      } catch (_) {
        await _fallbackToMediaKit();
      }
      return;
    }

    await _ensureMediaKitInitialized();
    final p = _player;
    if (p == null || _disposed || myGen != _openGen) return;
    await p.open(Media(target.url, httpHeaders: target.headers));
    if (_disposed || myGen != _openGen) return;
    _openingMedia = false;
    if (_pendingSeek != null && _pendingSeek!.inSeconds > 2) {
      unawaited(p.seek(_pendingSeek!));
      _seekApplied = true;
      _pendingSeek = null;
    }
    _armStallWatchdog();
  }

  Future<void> _openOfflineInMedia3({Duration? resumeAt}) async {
    final path = offlineFilePath;
    if (path == null || _nativeChannel == null) return;
    final startMs = (resumeAt != null && resumeAt.inSeconds > 2) ? resumeAt.inMilliseconds : 0;
    _pendingSeek = startMs > 0 ? resumeAt : null;
    _seekApplied = _pendingSeek == null;
    _lastOpenedUrl = path;
    _lastOpenedHeaders = const {};
    durNotifier.value = Duration.zero;
    posNotifier.value = _pendingSeek ?? Duration.zero;
    _routeBadge = 'OFFLINE VAULT';
    _buffering = true;
    _playing = true;
    _notify();
    try {
      await _openNativeChannel(url: path, cacheKey: path, headers: const {}, startMs: startMs, sniSplit: false);
    } catch (_) {
      await _fallbackToMediaKit();
    }
  }

  Future<void> _openOfflineInMediaKit({Duration? resumeAt}) async {
    final path = offlineFilePath;
    final p = _player;
    if (path == null || p == null) return;
    _routeBadge = 'OFFLINE VAULT';
    _buffering = true;
    _playing = true;
    _notify();
    await p.open(Media(path));
    if (resumeAt != null && resumeAt.inSeconds > 2) {
      await p.seek(resumeAt);
    }
  }

  Future<void> _fallbackToMediaKit() async {
    if (_fallingBackToMediaKit || !_useNativeMedia3 || _disposed) return;
    _fallingBackToMediaKit = true;
    _nativeInitTimeout?.cancel();
    _stallWatchdogTimer?.cancel();
    final resumeSec = (_pendingSeek != null && !_seekApplied)
        ? _pendingSeek!.inSeconds
        : (posNotifier.value.inSeconds > 2 ? posNotifier.value.inSeconds : _lastGoodPosSec);
    final resumeDur = resumeSec > 2 ? Duration(seconds: resumeSec) : null;

    final ch = _nativeChannel;
    _nativeChannel = null;
    if (ch != null) {
      ch.setMethodCallHandler(null);
      try {
        await ch.invokeMethod<void>('stop');
      } catch (_) {}
    }
    _useNativeMedia3 = false;
    _nativeViewReady = false;
    _buffering = true;
    _notify();

    await _ensureMediaKitInitialized();
    if (_disposed) return;
    if (offlineFilePath != null) {
      await _openOfflineInMediaKit(resumeAt: resumeDur);
    } else if (_lastOpenedUrl.isNotEmpty && _player != null) {
      await _player!.open(Media(_lastOpenedUrl, httpHeaders: _lastOpenedHeaders));
      if (resumeDur != null) await _player!.seek(resumeDur);
    } else {
      await openEpisode(_epIdx, variantIdx: _varIdx, resumeAt: resumeDur);
    }
  }

  Future<void> _ensureMediaKitInitialized() async {
    if (_mediaKitReady && _player != null && _videoController != null) return;
    final int bufBytes = Platform.isWindows
        ? 160 * 1024 * 1024
        : (DeviceEnv.isTv ? 48 * 1024 * 1024 : 96 * 1024 * 1024);
    final player = Player(configuration: PlayerConfiguration(bufferSize: bufBytes));
    final controller = VideoController(
      player,
      configuration: VideoControllerConfiguration(
        enableHardwareAcceleration: true,
        hwdec: Platform.isAndroid ? 'mediacodec' : 'auto',
      ),
    );
    _player = player;
    _videoController = controller;
    _mediaKitReady = true;
    _notify();

    await _setMpvProp('force-seekable', 'yes');
    await _setMpvProp('hr-seek', 'no');
    await _setMpvProp('volume-max', '200');
    await _setMpvProp('cache', 'yes');
    await _setMpvProp('cache-secs', Platform.isWindows ? '45' : (DeviceEnv.isTv ? '35' : '60'));
    await _setMpvProp('demuxer-max-bytes', Platform.isWindows ? '160MiB' : (DeviceEnv.isTv ? '64MiB' : '128MiB'));
    if (DeviceEnv.isTv || Platform.isWindows) {
      await _setMpvProp('framedrop', 'vo');
    }

    player.stream.position.listen((d) {
      if (_disposed || _useNativeMedia3) return;
      posNotifier.value = d;
      if (d.inSeconds > 0) _lastGoodPosSec = d.inSeconds;
    });
    player.stream.buffer.listen((d) {
      if (!_disposed && !_useNativeMedia3) bufNotifier.value = d;
    });
    player.stream.duration.listen((d) {
      if (!_disposed && !_useNativeMedia3 && d.inSeconds > 0) durNotifier.value = d;
    });
    player.stream.playing.listen((v) {
      if (_disposed || _useNativeMedia3 || _playing == v) return;
      _playing = v;
      _notify();
    });
    player.stream.buffering.listen((v) {
      if (_disposed || _useNativeMedia3 || _buffering == v) return;
      _buffering = v;
      _notify();
    });
    player.stream.tracks.listen((tracks) {
      if (_disposed || _useNativeMedia3) return;
      _audioTracks = tracks.audio
          .where((a) => a.id != 'auto' && a.id != 'no')
          .map((a) => PlayerTrackItem(id: a.id, title: a.title ?? a.language ?? a.id, language: a.language ?? ''))
          .toList();
      _subtitleTracks = [
        const PlayerTrackItem(id: 'no', title: 'Off'),
        ...tracks.subtitle
            .where((s) => s.id != 'auto' && s.id != 'no')
            .map((s) => PlayerTrackItem(id: s.id, title: s.title ?? s.language ?? s.id, language: s.language ?? '')),
      ];
      _selectedAudioId = player.state.track.audio.id;
      _selectedSubId = player.state.track.subtitle.id;
      _notify();
    });
    player.stream.completed.listen((done) {
      if (!_disposed && !_useNativeMedia3 && done) _handlePlaybackCompleted();
    });
  }

  Future<void> _setMpvProp(String key, String value) async {
    try {
      await (_player?.platform as dynamic)?.setProperty(key, value);
    } catch (_) {}
  }

  void _hydrateMirrorKey() {
    if (offlineFilePath != null) return;
    final ctx = _extractResolveContext();
    final key = ResolvePreloadCache.instance.makeKey(
      ctx['folderId'] as String,
      ctx['password'] as String,
      ctx['tfIds'] as List<String>,
    );
    _activeMirrorKey = ResolvePreloadCache.instance.getCached(key)?.mirrorKey ?? '';
  }

  Map<String, dynamic> _extractResolveContext() {
    final seasons = toMapListSafe(item['seasons']);
    final useSeason = seasons.isNotEmpty && serverSeasonIndex >= 0 && serverSeasonIndex < seasons.length;
    final folderId = useSeason ? toStrSafe(seasons[serverSeasonIndex]['folderId']) : toStrSafe(item['streamUrl']);
    final password = useSeason
        ? toStrSafe(seasons[serverSeasonIndex]['password'] ?? item['password'])
        : toStrSafe(item['password']);
    final tfList = toMapListSafe(item['targetFiles']);
    return {
      'folderId': folderId,
      'password': password,
      'tfIds': useSeason ? <String>[] : tfList.map((e) => toStrSafe(e['id'])).where((s) => s.isNotEmpty).toList(),
      'tfNames': useSeason ? <String>[] : tfList.map((e) => toStrSafe(e['name'])).where((s) => s.isNotEmpty).toList(),
    };
  }

  void _armStallWatchdog() {
    _stallWatchdogTimer?.cancel();
    if (offlineFilePath != null || _isFailingOver || _noMoreMirrors) return;
    _stallWatchdogTimer = Timer(const Duration(seconds: 15), () {
      if (_disposed || _isFailingOver || !_playing) return;
      if (_buffering && (posNotifier.value - _lastProgressPos).inMilliseconds.abs() < 400) {
        final ep = _currentEpisode;
        final is4k = (currentVariant?.qualityRank ?? 0) >= 400;
        if (Platform.isWindows && is4k && !_tried1080Stepdown && ep != null) {
          final idx1080 = ep.variants.indexWhere((v) => v.qualityRank == 300);
          if (idx1080 != -1 && idx1080 != _varIdx) {
            _tried1080Stepdown = true;
            unawaited(openEpisode(_epIdx, variantIdx: idx1080, resumeAt: posNotifier.value));
            return;
          }
        }
        unawaited(_triggerSilentFailover());
      }
    });
  }

  Future<void> _triggerSilentFailover() async {
    if (_isFailingOver || offlineFilePath != null || _disposed) return;
    _isFailingOver = true;
    _stallWatchdogTimer?.cancel();
    if (_activeMirrorKey.isNotEmpty) _failedMirrorKeys.add(_activeMirrorKey);
    final ctx = _extractResolveContext();
    final res = await ResolvePreloadCache.instance.resolveSilentRoundRobin(
      folderId: ctx['folderId'] as String,
      password: ctx['password'] as String,
      tfIds: ctx['tfIds'] as List<String>,
      tfNames: ctx['tfNames'] as List<String>,
      excludeAccounts: _failedMirrorKeys.toList(),
    );
    if (_disposed) return;
    if (res.noMoreMirrors || res.entry == null) {
      _noMoreMirrors = true;
      _isFailingOver = false;
      return;
    }
    final entry = res.entry!;
    final newGroups = MediaGrouper.groupFiles(entry.rawFiles, toStrSafe(item['title'], 'Play'));
    if (newGroups.isNotEmpty) {
      _episodes = newGroups;
      _activeToken = entry.token;
      _activeMirrorKey = entry.mirrorKey;
      final resumePos = _lastGoodPosSec > 2 ? Duration(seconds: _lastGoodPosSec) : null;
      await openEpisode(_epIdx, keepQualityLabel: currentVariant?.qualityLabel, resumeAt: resumePos, forceFreshRoute: true);
    }
    _isFailingOver = false;
  }

  void _handlePlaybackCompleted() {
    if (_openingMedia) return;
    final ep = _currentEpisode;
    final durSec = durNotifier.value.inSeconds;
    if (ep != null && ep.isEpisode && durSec > 15) {
      EpisodeProgressStore.saveEpisode(
        itemId: toStrSafe(item['id']),
        season: ep.season,
        episode: ep.episode,
        posSec: durSec,
        durSec: durSec,
        forceWatched: true,
      );
    }
    if (offlineFilePath == null && !_nextEpDismissed && _epIdx + 1 < _episodes.length) {
      playNextEpisode();
    }
  }

  void persistProgressNow({Duration? overridePos, int? overrideVarIdx}) {
    if (offlineFilePath != null) return;
    final durSec = durNotifier.value.inSeconds;
    final posSec = overridePos?.inSeconds ?? (posNotifier.value.inSeconds > 2 ? posNotifier.value.inSeconds : _lastGoodPosSec);
    if (durSec < 20 || posSec < 3) return;
    final ep = _currentEpisode;
    final title = toStrSafe(item['title']);
    final sub = (ep != null && ep.isEpisode) ? '$title • S${ep.season} E${ep.episode}' : title;
    final bd = toStrSafe(item['backdrop']).isNotEmpty ? toStrSafe(item['backdrop']) : toStrSafe(item['poster']);
    unawaited(ContinueWatchingStore.saveEntry(
      itemId: toStrSafe(item['id']),
      title: title,
      subtitle: sub,
      backdrop: bd,
      posSec: posSec,
      durSec: durSec,
      epIdx: _epIdx,
      season: ep?.season ?? 0,
      episode: ep?.episode ?? 0,
      varIdx: overrideVarIdx ?? _varIdx,
      quality: currentVariant?.qualityLabel ?? '',
      serverSeasonIdx: serverSeasonIndex,
    ));
    if (ep != null && ep.isEpisode) {
      unawaited(EpisodeProgressStore.saveEpisode(
        itemId: toStrSafe(item['id']),
        season: ep.season,
        episode: ep.episode,
        posSec: posSec,
        durSec: durSec,
      ));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _openGen++;
    _nativeInitTimeout?.cancel();
    _stallWatchdogTimer?.cancel();
    _progressSaveTimer?.cancel();
    _stepSeekTimer?.cancel();
    persistProgressNow();
    unawaited(CloudSyncEngine.instance.pushNow());
    _nativeChannel?.setMethodCallHandler(null);
    _nativeChannel = null;
    _player?.dispose();
    posNotifier.dispose();
    bufNotifier.dispose();
    durNotifier.dispose();
    final dir = _mpvCacheDir;
    if (dir != null) dir.delete(recursive: true).catchError((_) => dir);
    if (Platform.isWindows && DesktopWindowBridge.isFullscreen) {
      unawaited(DesktopWindowBridge.setFullscreen(false));
    }
    if ((Platform.isAndroid || Platform.isIOS) && !DeviceEnv.isTv) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    }
    super.dispose();
  }
}
