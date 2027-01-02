import 'package:flutter/material.dart';
import '../main.dart';
import '../player/cine_player_screen.dart';
import 'anime_service.dart';

class AnimeScreen extends StatefulWidget {
  final String deviceId;
  final String userName;
  final String phoneModel;

  const AnimeScreen({
    super.key,
    required this.deviceId,
    required this.userName,
    required this.phoneModel,
  });

  @override
  State<AnimeScreen> createState() => _AnimeScreenState();
}

class _AnimeScreenState extends State<AnimeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<AnimeProviderItem> _providers = [];
  List<AnimeCardItem> _items = [];
  String _selectedProvider = 'all';
  bool _loading = true;
  String? _error;
  String _activeQuery = '';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final providers = await AnimeService.instance.fetchProviders();
      if (!mounted) return;
      _providers = providers;
      if (_providers.isEmpty) {
        setState(() {
          _items = [];
          _loading = false;
          _error = 'Admin Panel-la Phisher repo sync panni oru Anime site Install pannu!';
        });
        return;
      }
      if (_selectedProvider != 'all' &&
          !_providers.any((p) => p.id == _selectedProvider)) {
        _selectedProvider = 'all';
      }
      await _loadCatalog();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = _activeQuery.isEmpty
          ? await AnimeService.instance.fetchHome(provider: _selectedProvider)
          : await AnimeService.instance.searchAnime(_activeQuery, provider: _selectedProvider);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openWorkerConfigDialog() async {
    final current = await AnimeService.instance.getBaseUrl();
    if (!mounted) return;
    final ctrl = TextEditingController(text: current);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF12141E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: const Color(0xFFD4AF37).withAlpha(110)),
        ),
        title: const Text(
          'Anime Repo Worker URL',
          style: TextStyle(color: Color(0xFFF5D77F), fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Un anime-repo-engine Cloudflare Worker URL paste pannu (Video direct play aagum, proxy illa):',
              style: TextStyle(fontSize: 12.5, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TvTextField(
              controller: ctrl,
              decoration: InputDecoration(
                hintText: 'https://anime-repo-engine.yourname.workers.dev',
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 12.5),
                filled: true,
                fillColor: const Color(0xFF0A0C12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withAlpha(35)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD4AF37),
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save & Reload', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (saved == true) {
      await AnimeService.instance.setBaseUrl(ctrl.text);
      await _bootstrap();
    }
  }

  void _openAnimeDetail(AnimeCardItem card) {
    pushCinematic<void>(
      context,
      AnimeDetailScreen(
        card: card,
        deviceId: widget.deviceId,
        userName: widget.userName,
        phoneModel: widget.phoneModel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1100 ? 6 : (width >= 750 ? 4 : 3);
    final bottomPad = (DeviceEnv.isTv || width >= 840) ? 28.0 : 108.0;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF090B12), Color(0xFF05060A)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFD4AF37), Color(0xFF9C7A1C)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'ANIME',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _providers.isEmpty
                          ? 'CloudStream Repo Extensions'
                          : '${_providers.length} Installed Extension${_providers.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  LiquidTap(
                    onTap: _bootstrap,
                    child: const FastLiquidGlass(
                      borderRadius: 12,
                      padding: EdgeInsets.all(9),
                      child: Icon(Icons.refresh_rounded, size: 19, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  LiquidTap(
                    onTap: _openWorkerConfigDialog,
                    child: FastLiquidGlass(
                      borderRadius: 12,
                      borderColor: const Color(0xFFD4AF37).withAlpha(110),
                      padding: const EdgeInsets.all(9),
                      child: const Icon(Icons.settings_ethernet_rounded,
                          size: 19, color: Color(0xFFF5D77F)),
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TvTextField(
                      controller: _searchCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (v) {
                        _activeQuery = v.trim();
                        _loadCatalog();
                      },
                      decoration: InputDecoration(
                        hintText: 'Search anime (Naruto, One Piece, Solo Leveling)...',
                        hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFF5D77F)),
                        suffixIcon: _activeQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, color: Colors.white54),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _activeQuery = '';
                                  _loadCatalog();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: const Color(0xFF121520),
                        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.white.withAlpha(25)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.white.withAlpha(25)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFD4AF37)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  LiquidTap(
                    onTap: () {
                      _activeQuery = _searchCtrl.text.trim();
                      _loadCatalog();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFD4AF37), Color(0xFFA8831E)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Go',
                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Installed Provider Pills
            if (_providers.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  children: [
                    _buildProviderPill('all', 'All Sites'),
                    ..._providers.map((p) => _buildProviderPill(p.id, p.name)),
                  ],
                ),
              ),

            // Content Area
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: FastLiquidGlass(
                              borderRadius: 20,
                              padding: const EdgeInsets.all(20),
                              borderColor: const Color(0xFFD4AF37).withAlpha(80),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.extension_rounded,
                                      size: 40, color: Color(0xFFF5D77F)),
                                  const SizedBox(height: 12),
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFD4AF37),
                                          foregroundColor: Colors.black,
                                        ),
                                        onPressed: _openWorkerConfigDialog,
                                        child: const Text('Set Worker URL',
                                            style: TextStyle(fontWeight: FontWeight.w800)),
                                      ),
                                      const SizedBox(width: 10),
                                      OutlinedButton(
                                        onPressed: _bootstrap,
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? const Center(
                              child: Text('No anime found', style: TextStyle(color: Colors.white54)),
                            )
                          : RefreshIndicator(
                              color: const Color(0xFFD4AF37),
                              onRefresh: _loadCatalog,
                              child: GridView.builder(
                                padding: EdgeInsets.fromLTRB(14, 10, 14, bottomPad),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  childAspectRatio: 0.62,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: _items.length,
                                itemBuilder: (_, idx) {
                                  final a = _items[idx];
                                  return LiquidTap(
                                    onTap: () => _openAnimeDetail(a),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF11131C),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: Colors.white.withAlpha(22)),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                CineImage(url: a.poster, fit: BoxFit.cover),
                                                Positioned(
                                                  top: 6,
                                                  left: 6,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black.withAlpha(185),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(
                                                          color: const Color(0xFFD4AF37).withAlpha(120)),
                                                    ),
                                                    child: Text(
                                                      a.providerName,
                                                      style: const TextStyle(
                                                        fontSize: 9.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: Color(0xFFF5D77F),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  bottom: 6,
                                                  right: 6,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black.withAlpha(190),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      a.dubCount > 0
                                                          ? 'SUB ${a.subCount} • DUB ${a.dubCount}'
                                                          : 'EP ${a.subCount}',
                                                      style: const TextStyle(
                                                        fontSize: 9.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
                                            child: Text(
                                              a.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11.8,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderPill(String id, String label) {
    final active = _selectedProvider == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: LiquidTap(
        onTap: () {
          if (_selectedProvider == id) return;
          setState(() => _selectedProvider = id);
          _loadCatalog();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? const Color(0xFFD4AF37) : const Color(0xFF141724),
            border: Border.all(
              color: active ? const Color(0xFFF5D77F) : Colors.white.withAlpha(30),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w900 : FontWeight.w600,
              color: active ? Colors.black : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class AnimeDetailScreen extends StatefulWidget {
  final AnimeCardItem card;
  final String deviceId;
  final String userName;
  final String phoneModel;

  const AnimeDetailScreen({
    super.key,
    required this.card,
    required this.deviceId,
    required this.userName,
    required this.phoneModel,
  });

  @override
  State<AnimeDetailScreen> createState() => _AnimeDetailScreenState();
}

class _AnimeDetailScreenState extends State<AnimeDetailScreen> {
  AnimeDetailInfo? _info;
  bool _loading = true;
  bool _dubMode = false;
  bool _resolvingStream = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final info = await AnimeService.instance.fetchInfo(widget.card.provider, widget.card.id);
      if (!mounted) return;
      setState(() {
        _info = info;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _playEpisode(AnimeEpisodeEntry ep) async {
    if (_resolvingStream) return;
    setState(() => _resolvingStream = true);
    try {
      final useDub = _dubMode && ep.hasDub;
      final watch = await AnimeService.instance.fetchWatch(
        widget.card.provider,
        ep.episodeId,
        dub: useDub,
      );
      if (!mounted) return;
      if (watch.streams.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No direct ${useDub ? "DUB" : "SUB"} stream found for EP ${ep.numberLabel}')),
        );
        return;
      }

      final variants = <QualityVariant>[];
      for (int i = 0; i < watch.streams.length; i++) {
        final s = watch.streams[i];
        final qLow = s.quality.toLowerCase();
        final rank = qLow.contains('1080')
            ? 300
            : (qLow.contains('720') ? 200 : (qLow.contains('480') ? 100 : 250 - i));
        variants.add(
          QualityVariant(
            raw: <String, dynamic>{
              'is_direct_anime': true,
              'direct_headers': s.headers,
              'external_subtitles': watch.subtitles,
              'server': s.server,
              'isM3U8': s.isM3U8,
            },
            qualityLabel: '${s.quality} (${s.server})',
            qualityRank: rank,
            extraTags: useDub ? 'DUB DIRECT' : 'SUB DIRECT',
            sizeBytes: 0,
            directUrl: s.url,
            fileName: '${_info?.title ?? widget.card.title} - EP ${ep.numberLabel}.m3u8',
          ),
        );
      }

      final group = EpisodeGroup(
        season: 1,
        episode: ep.numberInt,
        title: ep.title,
        variants: variants,
      );

      final itemMap = <String, dynamic>{
        'id': 'anime_${widget.card.provider}_${widget.card.id}',
        'title': _info?.title ?? widget.card.title,
        'poster': _info?.poster ?? widget.card.poster,
        'backdrop': _info?.banner ?? widget.card.poster,
        'type': 'series',
        'is_direct_anime': true,
      };

      await pushCinematic<void>(
        context,
        CinePlayerScreen(
          item: itemMap,
          episodes: [group],
          startEpisodeIndex: 0,
          startVariantIndex: 0,
          token: '',
          relays: const <String>[],
          deviceId: widget.deviceId,
          userName: widget.userName,
          phoneModel: widget.phoneModel,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stream Error: ${e.toString().replaceFirst("Exception: ", "")}')),
      );
    } finally {
      if (mounted) setState(() => _resolvingStream = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    final eps = info?.episodes ?? const <AnimeEpisodeEntry>[];
    final hasAnyDub = eps.any((e) => e.hasDub);

    return Scaffold(
      backgroundColor: const Color(0xFF06070C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          info?.title ?? widget.card.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: Stack(
        children: [
          if (_loading)
            const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)))
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: _loadInfo, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          else
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: CineImage(
                        url: info?.poster ?? widget.card.poster,
                        width: 115,
                        height: 165,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info?.title ?? widget.card.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _chip(widget.card.providerName, gold: true),
                              if ((info?.type ?? '').isNotEmpty) _chip(info!.type),
                              if ((info?.score ?? '').isNotEmpty) _chip('★ ${info!.score}'),
                              _chip('${eps.length} Episodes'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if ((info?.description ?? '').isNotEmpty)
                            Text(
                              info!.description,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.2, color: Colors.white70, height: 1.35),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Episodes (Direct Play)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    if (hasAnyDub)
                      Row(
                        children: [
                          _audioBtn('SUB', !_dubMode, () => setState(() => _dubMode = false)),
                          const SizedBox(width: 6),
                          _audioBtn('DUB', _dubMode, () => setState(() => _dubMode = true)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: eps.map((ep) {
                    final dubOk = !_dubMode || ep.hasDub;
                    return LiquidTap(
                      onTap: () => _playEpisode(ep),
                      child: Container(
                        width: 78,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                        decoration: BoxDecoration(
                          color: dubOk ? const Color(0xFF141826) : const Color(0xFF0E1018),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: dubOk
                                ? const Color(0xFFD4AF37).withAlpha(90)
                                : Colors.white.withAlpha(18),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'EP ${ep.numberLabel}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: dubOk ? Colors.white : Colors.white38,
                              ),
                            ),
                            if (ep.hasDub)
                              const Text(
                                'SUB/DUB',
                                style: TextStyle(fontSize: 8.5, color: Color(0xFFF5D77F)),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          if (_resolvingStream)
            Container(
              color: Colors.black.withAlpha(160),
              child: const Center(
                child: FastLiquidGlass(
                  borderRadius: 18,
                  padding: EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFD4AF37)),
                      ),
                      SizedBox(width: 12),
                      Text('Fetching Direct Stream...', style: TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(String text, {bool gold = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: gold ? const Color(0xFFD4AF37).withAlpha(40) : Colors.white.withAlpha(18),
          borderRadius: BorderRadius.circular(8),
          border: gold ? Border.all(color: const Color(0xFFD4AF37).withAlpha(140)) : null,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: gold ? const Color(0xFFF5D77F) : Colors.white70,
          ),
        ),
      );

  Widget _audioBtn(String label, bool active, VoidCallback onTap) => LiquidTap(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFD4AF37) : const Color(0xFF151824),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: active ? Colors.black : Colors.white60,
            ),
          ),
        ),
      );
}
