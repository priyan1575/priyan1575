import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../main.dart';

class AnimeProviderItem {
  final String id;
  final String name;
  final String icon;
  final String language;
  final String engine;
  final int priority;

  const AnimeProviderItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.language,
    required this.engine,
    required this.priority,
  });

  factory AnimeProviderItem.fromJson(Map<String, dynamic> j) => AnimeProviderItem(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        icon: (j['icon'] ?? '').toString(),
        language: (j['language'] ?? 'en').toString(),
        engine: (j['engine'] ?? 'universal_anime').toString(),
        priority: (j['priority'] is int)
            ? j['priority'] as int
            : int.tryParse('${j['priority']}') ?? 100,
      );
}

class AnimeCardItem {
  final String id;
  final String title;
  final String altTitle;
  final String poster;
  final String type;
  final int subCount;
  final int dubCount;
  final String provider;
  final String providerName;
  final String score;

  const AnimeCardItem({
    required this.id,
    required this.title,
    required this.altTitle,
    required this.poster,
    required this.type,
    required this.subCount,
    required this.dubCount,
    required this.provider,
    required this.providerName,
    required this.score,
  });

  factory AnimeCardItem.fromJson(Map<String, dynamic> j) {
    final eps = (j['episodes'] is Map) ? j['episodes'] as Map : const {};
    return AnimeCardItem(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? 'Untitled').toString(),
      altTitle: (j['altTitle'] ?? '').toString(),
      poster: (j['poster'] ?? '').toString(),
      type: (j['type'] ?? 'TV').toString(),
      subCount: int.tryParse('${eps['sub'] ?? 0}') ?? 0,
      dubCount: int.tryParse('${eps['dub'] ?? 0}') ?? 0,
      provider: (j['provider'] ?? '').toString(),
      providerName: (j['providerName'] ?? j['provider'] ?? '').toString(),
      score: j['score'] == null ? '' : '${j['score']}',
    );
  }
}

class AnimeEpisodeEntry {
  final String episodeId;
  final String numberLabel;
  final int numberInt;
  final String title;
  final bool hasSub;
  final bool hasDub;

  const AnimeEpisodeEntry({
    required this.episodeId,
    required this.numberLabel,
    required this.numberInt,
    required this.title,
    required this.hasSub,
    required this.hasDub,
  });

  factory AnimeEpisodeEntry.fromJson(Map<String, dynamic> j) {
    final numStr = (j['number'] ?? '1').toString();
    final numInt = int.tryParse(numStr.split('.').first) ?? 1;
    return AnimeEpisodeEntry(
      episodeId: (j['episodeId'] ?? '').toString(),
      numberLabel: numStr,
      numberInt: numInt,
      title: (j['title'] ?? 'Episode $numStr').toString(),
      hasSub: j['hasSub'] != false,
      hasDub: j['hasDub'] == true,
    );
  }
}

class AnimeDetailInfo {
  final String id;
  final String title;
  final String altTitle;
  final String description;
  final String poster;
  final String banner;
  final List<String> genres;
  final String score;
  final String status;
  final String type;
  final String provider;
  final String providerName;
  final List<AnimeEpisodeEntry> episodes;

  const AnimeDetailInfo({
    required this.id,
    required this.title,
    required this.altTitle,
    required this.description,
    required this.poster,
    required this.banner,
    required this.genres,
    required this.score,
    required this.status,
    required this.type,
    required this.provider,
    required this.providerName,
    required this.episodes,
  });

  factory AnimeDetailInfo.fromJson(Map<String, dynamic> j) {
    final rawGenres = (j['genres'] is List) ? j['genres'] as List : const [];
    final rawEps = (j['episodes'] is List) ? j['episodes'] as List : const [];
    return AnimeDetailInfo(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? 'Untitled').toString(),
      altTitle: (j['altTitle'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      poster: (j['poster'] ?? '').toString(),
      banner: (j['banner'] ?? j['poster'] ?? '').toString(),
      genres: rawGenres.map((e) => e.toString()).toList(),
      score: j['score'] == null ? '' : '${j['score']}',
      status: (j['status'] ?? '').toString(),
      type: (j['type'] ?? 'TV').toString(),
      provider: (j['provider'] ?? '').toString(),
      providerName: (j['providerName'] ?? j['provider'] ?? '').toString(),
      episodes: rawEps
          .whereType<Map>()
          .map((e) => AnimeEpisodeEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class AnimeDirectStream {
  final String url;
  final String quality;
  final bool isM3U8;
  final String server;
  final Map<String, String> headers;

  const AnimeDirectStream({
    required this.url,
    required this.quality,
    required this.isM3U8,
    required this.server,
    required this.headers,
  });

  factory AnimeDirectStream.fromJson(Map<String, dynamic> j) {
    final hdr = <String, String>{};
    if (j['headers'] is Map) {
      (j['headers'] as Map).forEach((k, v) {
        if (k != null && v != null && v.toString().isNotEmpty) {
          hdr[k.toString()] = v.toString();
        }
      });
    }
    return AnimeDirectStream(
      url: (j['url'] ?? '').toString(),
      quality: (j['quality'] ?? 'Auto').toString(),
      isM3U8: j['isM3U8'] == true,
      server: (j['server'] ?? 'Direct').toString(),
      headers: hdr,
    );
  }
}

class AnimeWatchResult {
  final String provider;
  final String episodeId;
  final String audio;
  final List<AnimeDirectStream> streams;
  final List<Map<String, String>> subtitles;

  const AnimeWatchResult({
    required this.provider,
    required this.episodeId,
    required this.audio,
    required this.streams,
    required this.subtitles,
  });

  factory AnimeWatchResult.fromJson(Map<String, dynamic> j) {
    final rawStreams = (j['streams'] is List) ? j['streams'] as List : const [];
    final rawSubs = (j['subtitles'] is List) ? j['subtitles'] as List : const [];
    return AnimeWatchResult(
      provider: (j['provider'] ?? '').toString(),
      episodeId: (j['episodeId'] ?? '').toString(),
      audio: (j['audio'] ?? 'sub').toString(),
      streams: rawStreams
          .whereType<Map>()
          .map((e) => AnimeDirectStream.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.url.isNotEmpty)
          .toList(),
      subtitles: rawSubs
          .whereType<Map>()
          .map((e) => <String, String>{
                'lang': (e['lang'] ?? 'English').toString(),
                'url': (e['url'] ?? '').toString(),
              })
          .where((s) => (s['url'] ?? '').isNotEmpty)
          .toList(),
    );
  }
}

class AnimeService {
  AnimeService._();
  static final AnimeService instance = AnimeService._();

  static const String _defaultWorkerUrl =
      'https://anime-repo-engine.bentenallseries.workers.dev';
  static const String _allAnimeApi = 'https://api.allanime.day/api';
  static const String _allAnimeRef = 'https://allmanga.to';
  static const String _firefoxUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:121.0) Gecko/20100101 Firefox/121.0';
  static const String _chromeUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
  static const List<String> _paheHosts = [
    'https://animepahe.ru',
    'https://animepahe.si',
    'https://animepahe.org',
  ];

  String get _baseUrl {
    final cfg = ANIME_WORKER_URL.trim().replaceAll(RegExp(r'/+$'), '');
    return cfg.isNotEmpty ? cfg : _defaultWorkerUrl;
  }

  // Smart HTTP GET with automatic DoH + SNI-Split fallback (bypasses ISP DNS/SNI blocks!)
  Future<String?> _smartGetText(
    String url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 12),
  }) async {
    // Shot 1: Built-in DoH HttpClient (fast, ISP-DNS-proof)
    for (final sniSplit in const [false, true]) {
      HttpClient? client;
      try {
        client = DohResolver.createHttpClient(timeout: timeout, sniSplit: sniSplit);
        final req = await client.getUrl(Uri.parse(url)).timeout(timeout);
        headers.forEach((k, v) => req.headers.set(k, v));
        final res = await req.close().timeout(timeout);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final bytes = await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b)).timeout(timeout);
          return utf8.decode(bytes, allowMalformed: true);
        }
        try {
          await res.drain<void>().timeout(const Duration(milliseconds: 500));
        } catch (_) {}
        if (res.statusCode == 404 || res.statusCode == 401) {
          return null;
        }
      } catch (_) {
        // Retry with SNI-Split or standard http
      } finally {
        client?.close(force: true);
      }
    }

    // Shot 2: Standard http fallback
    try {
      final resp = await http.get(Uri.parse(url), headers: headers).timeout(timeout);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return utf8.decode(resp.bodyBytes, allowMalformed: true);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Duration timeout = const Duration(seconds: 16),
  }) async {
    final base = _baseUrl;
    final text = await _smartGetText(
      '$base$path',
      headers: const {'Accept': 'application/json', 'User-Agent': _chromeUa},
      timeout: timeout,
    );
    if (text == null || text.isEmpty) {
      throw Exception('Unable to reach server.');
    }
    final body = jsonDecode(text);
    if (body is! Map<String, dynamic>) {
      throw Exception('Unable to load anime right now.');
    }
    if (body['ok'] == false) {
      throw Exception('Unable to load anime right now. Please try again.');
    }
    return body;
  }

  Future<List<AnimeProviderItem>> fetchProviders() async {
    final data = await _getJson('/api/app/providers');
    final raw = (data['providers'] is List) ? data['providers'] as List : const [];
    return raw
        .whereType<Map>()
        .map((e) => AnimeProviderItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<AnimeCardItem>> fetchHome({String provider = 'all', int page = 1}) async {
    final data = await _getJson(
      '/api/app/home?provider=${Uri.encodeQueryComponent(provider)}&page=$page',
    );
    final sections = (data['sections'] is List) ? data['sections'] as List : const [];
    final out = <AnimeCardItem>[];
    for (final s in sections) {
      if (s is Map && s['items'] is List) {
        for (final item in (s['items'] as List)) {
          if (item is Map) {
            out.add(AnimeCardItem.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    }
    return out;
  }

  Future<List<AnimeCardItem>> searchAnime(String query, {String provider = 'all'}) async {
    final data = await _getJson(
      '/api/app/search?q=${Uri.encodeQueryComponent(query)}&provider=${Uri.encodeQueryComponent(provider)}',
    );
    final groups = (data['groups'] is List) ? data['groups'] as List : const [];
    final out = <AnimeCardItem>[];
    for (final g in groups) {
      if (g is Map && g['items'] is List) {
        for (final item in (g['items'] as List)) {
          if (item is Map) {
            out.add(AnimeCardItem.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    }
    return out;
  }

  Future<AnimeDetailInfo> fetchInfo(String provider, String id) async {
    final data = await _getJson(
      '/api/app/info?provider=${Uri.encodeQueryComponent(provider)}&id=${Uri.encodeQueryComponent(id)}',
    );
    final raw = data['data'];
    if (raw is! Map) throw Exception('Anime details unavailable.');
    return AnimeDetailInfo.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<AnimeWatchResult> fetchWatch(
    String provider,
    String episodeId, {
    bool dub = false,
  }) async {
    // Parse hints directly from episodeId so On-Device Resolver starts IMMEDIATELY in parallel!
    String hintShowId = '';
    String hintTitle = '';
    String hintEp = '1';
    String hintPaheAnime = '';
    String hintPaheEp = '';
    String hintSaltUrl = '';

    if (episodeId.startsWith('aa::')) {
      final parts = episodeId.split('::');
      if (parts.length >= 3) {
        hintShowId = parts[1];
        hintEp = parts[2];
        if (parts.length >= 4) {
          hintTitle = _safeDecode(parts[3]);
        }
      }
    } else if (episodeId.startsWith('al::')) {
      final parts = episodeId.split('::');
      if (parts.length >= 4) {
        hintEp = parts[2];
        hintTitle = _safeDecode(parts[3]);
      }
    } else if (episodeId.startsWith('pahe::')) {
      final parts = episodeId.split('::');
      if (parts.length >= 3) {
        hintPaheAnime = parts[1];
        hintPaheEp = parts[2];
      }
    } else if (episodeId.startsWith('salt::')) {
      hintSaltUrl = _safeDecode(episodeId.substring(6));
    }

    final mergedStreams = <AnimeDirectStream>[];
    final mergedSubs = <Map<String, String>>[];

    // Run Worker + On-Device Residential IP Engines IN PARALLEL (1-2 sec direct play!)
    await Future.wait([
      // 1. Worker /api/app/watch (picks up configured Aniwatch/Consumet or server scrapers)
      () async {
        try {
          final data = await _getJson(
            '/api/app/watch?provider=${Uri.encodeQueryComponent(provider)}'
            '&episodeId=${Uri.encodeQueryComponent(episodeId)}&dub=$dub',
            timeout: const Duration(seconds: 9),
          );
          if (data['data'] is Map) {
            final raw = Map<String, dynamic>.from(data['data'] as Map);
            final parsed = AnimeWatchResult.fromJson(raw);
            mergedStreams.addAll(parsed.streams);
            mergedSubs.addAll(parsed.subtitles);
            if (hintTitle.isEmpty && raw['client_resolve'] is Map) {
              final cr = raw['client_resolve'] as Map;
              hintTitle = (cr['title'] ?? '').toString();
              if (hintShowId.isEmpty) hintShowId = (cr['allanime_id'] ?? '').toString();
            }
          }
        } catch (_) {}
      }(),

      // 2. On-Device AllAnime Direct (User's Residential IP + DoH -> Zero Datacenter Captcha!)
      if (hintShowId.isNotEmpty || hintTitle.isNotEmpty)
        () async {
          try {
            final res = await _resolveAllAnimeOnDevice(
              showId: hintShowId,
              title: hintTitle,
              epNum: hintEp,
              dub: dub,
            );
            mergedStreams.addAll(res.streams);
            mergedSubs.addAll(res.subtitles);
          } catch (_) {}
        }(),

      // 3. On-Device AnimePahe + Pure-Dart Kwik Unpacker (User's Residential IP + DoH!)
      if (hintPaheAnime.isNotEmpty || hintTitle.isNotEmpty)
        () async {
          try {
            final res = await _resolveAnimePaheOnDevice(
              animeSession: hintPaheAnime,
              epSession: hintPaheEp,
              title: hintTitle,
              epNum: hintEp,
              dub: dub,
            );
            mergedStreams.addAll(res);
          } catch (_) {}
        }(),

      // 4. On-Device AnimeSalt Direct (Tamil/Hindi/Eng)
      if (hintSaltUrl.isNotEmpty)
        () async {
          try {
            final res = await _resolveAnimeSaltOnDevice(hintSaltUrl);
            mergedStreams.addAll(res);
          } catch (_) {}
        }(),
    ]);

    // Deduplicate and rank HLS (.m3u8) + 1080p first
    final seen = <String>{};
    final uniqueStreams = mergedStreams.where((s) => s.url.isNotEmpty && seen.add(s.url)).toList()
      ..sort((a, b) {
        final hlsCmp = (b.isM3U8 ? 1 : 0).compareTo(a.isM3U8 ? 1 : 0);
        if (hlsCmp != 0) return hlsCmp;
        return _qualityScore(b.quality).compareTo(_qualityScore(a.quality));
      });

    final seenSub = <String>{};
    final uniqueSubs = mergedSubs
        .where((s) => (s['url'] ?? '').isNotEmpty && seenSub.add(s['url']!))
        .toList();

    return AnimeWatchResult(
      provider: provider,
      episodeId: episodeId,
      audio: dub ? 'dub' : 'sub',
      streams: uniqueStreams,
      subtitles: uniqueSubs,
    );
  }

  static String _safeDecode(String s) {
    try {
      return Uri.decodeComponent(s);
    } catch (_) {
      return s;
    }
  }

  static int _qualityScore(String q) {
    final l = q.toLowerCase();
    if (l.contains('1080')) return 1080;
    if (l.contains('720')) return 720;
    if (l.contains('480')) return 480;
    if (l.contains('360')) return 360;
    return 800;
  }

  // ===========================================================================
  // PURE-DART PACKER UNPACKER (For Kwik / AnimePahe / Embeds)
  // ===========================================================================
  static String _unpackPacker(String html) {
    final re = RegExp(
      r"eval\(function\(p,a,c,k,e,[dr]\)\{[\s\S]*?\}\('([\s\S]*?)',(\d+),(\d+),'([^']+)'\.split\('\|'\)",
    );
    final m = re.firstMatch(html);
    if (m == null) return '';
    var p = (m.group(1) ?? '').replaceAll(r"\'", "'").replaceAll(r'\\', r'\');
    final a = int.tryParse(m.group(2) ?? '36') ?? 36;
    var c = int.tryParse(m.group(3) ?? '0') ?? 0;
    final k = (m.group(4) ?? '').split('|');

    String encodeBase(int num) {
      final first = num < a ? '' : encodeBase(num ~/ a);
      final rem = num % a;
      final digit = rem > 35 ? String.fromCharCode(rem + 29) : rem.toRadixString(36);
      return first + digit;
    }

    while (c-- > 0) {
      if (c < k.length && k[c].isNotEmpty) {
        final token = encodeBase(c);
        p = p.replaceAll(RegExp('\\b${RegExp.escape(token)}\\b'), k[c]);
      }
    }
    return p;
  }

  // ===========================================================================
  // ON-DEVICE ENGINE 1: ALLANIME DIRECT (Residential IP + DoH)
  // ===========================================================================
  static String _decodeAllAnimeHex(String encoded) {
    if (encoded.isEmpty) return '';
    if (encoded.startsWith('http')) return encoded;
    if (!encoded.startsWith('--')) return encoded;
    final hex = encoded.substring(2);
    final sb = StringBuffer();
    for (int i = 0; i + 1 < hex.length; i += 2) {
      final b = int.tryParse(hex.substring(i, i + 2), radix: 16);
      if (b != null) sb.writeCharCode(b ^ 56);
    }
    return sb.toString().replaceFirst('/clock', '/clock.json');
  }

  Future<Map<String, dynamic>?> _allAnimeGqlDirect(
    String query,
    Map<String, dynamic> variables,
  ) async {
    final url =
        '$_allAnimeApi?variables=${Uri.encodeQueryComponent(jsonEncode(variables))}'
        '&query=${Uri.encodeQueryComponent(query)}';
    final txt = await _smartGetText(
      url,
      headers: const {
        'User-Agent': _firefoxUa,
        'Referer': _allAnimeRef,
        'Accept': 'application/json, */*',
      },
      timeout: const Duration(seconds: 10),
    );
    if (txt == null || txt.isEmpty) return null;
    try {
      final j = jsonDecode(txt);
      if (j is Map<String, dynamic> && j['data'] != null && j['errors'] == null) {
        return j;
      }
    } catch (_) {}
    return null;
  }

  Future<String> _searchAllAnimeShowIdDirect(String title) async {
    if (title.trim().isEmpty) return '';
    const q = r'''query($search: SearchInput, $limit: Int, $page: Int, $translationType: VaildTranslationTypeEnumType, $countryOrigin: VaildCountryOriginEnumType) {
      shows(search: $search, limit: $limit, page: $page, translationType: $translationType, countryOrigin: $countryOrigin) {
        edges { _id name englishName }
      }
    }''';
    final res = await _allAnimeGqlDirect(q, {
      'search': {'allowAdult': false, 'allowUnknown': false, 'query': title.trim()},
      'limit': 5,
      'page': 1,
      'translationType': 'sub',
      'countryOrigin': 'ALL',
    });
    final edges = (res?['data']?['shows']?['edges'] is List)
        ? res!['data']['shows']['edges'] as List
        : const [];
    if (edges.isNotEmpty && edges.first is Map) {
      return (edges.first['_id'] ?? '').toString();
    }
    return '';
  }

  Future<AnimeWatchResult> _resolveAllAnimeOnDevice({
    required String showId,
    required String title,
    required String epNum,
    required bool dub,
  }) async {
    final streams = <AnimeDirectStream>[];
    final subtitles = <Map<String, String>>[];

    var targetShowId = showId.trim();
    if (targetShowId.isEmpty && title.trim().isNotEmpty) {
      targetShowId = await _searchAllAnimeShowIdDirect(title);
    }
    if (targetShowId.isEmpty) {
      return const AnimeWatchResult(
        provider: '',
        episodeId: '',
        audio: 'sub',
        streams: [],
        subtitles: [],
      );
    }

    const epQuery = r'''query($showId: String!, $translationType: VaildTranslationTypeEnumType!, $episodeString: String!) {
      episode(showId: $showId, translationType: $translationType, episodeString: $episodeString) {
        episodeString
        sourceUrls
      }
    }''';
    final data = await _allAnimeGqlDirect(epQuery, {
      'showId': targetShowId,
      'translationType': dub ? 'dub' : 'sub',
      'episodeString': epNum,
    });

    final rawSources = (data?['data']?['episode']?['sourceUrls'] is List)
        ? data!['data']['episode']['sourceUrls'] as List
        : const [];

    final candidates = rawSources
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => (e['sourceUrl'] ?? '').toString().isNotEmpty)
        .toList()
      ..sort((a, b) {
        final pa = (a['priority'] is num) ? (a['priority'] as num).toDouble() : 0.0;
        final pb = (b['priority'] is num) ? (b['priority'] as num).toDouble() : 0.0;
        return pb.compareTo(pa);
      });

    await Future.wait(candidates.take(8).map((src) async {
      try {
        var decoded = _decodeAllAnimeHex((src['sourceUrl'] ?? '').toString());
        if (decoded.startsWith('/')) {
          decoded = 'https://allanime.day$decoded';
        }
        final serverName = (src['sourceName'] ?? 'Direct').toString();

        if (decoded.contains('clock.json')) {
          final txt = await _smartGetText(
            decoded,
            headers: const {'User-Agent': _firefoxUa, 'Referer': _allAnimeRef},
            timeout: const Duration(seconds: 9),
          );
          if (txt == null || txt.isEmpty) return;
          final j = jsonDecode(txt);
          if (j is! Map) return;
          final links = (j['links'] is List) ? j['links'] as List : const [];
          for (final item in links) {
            if (item is! Map) continue;
            final linkUrl = (item['link'] ?? item['src'] ?? '').toString().trim();
            if (linkUrl.isEmpty || !linkUrl.startsWith('http')) continue;
            final hdrMap = (item['headers'] is Map) ? item['headers'] as Map : const {};
            final ref = (hdrMap['Referer'] ?? _allAnimeRef).toString();
            final isHls = item['hls'] == true || linkUrl.toLowerCase().contains('.m3u8');
            streams.add(AnimeDirectStream(
              url: linkUrl,
              quality: (item['resolutionStr'] ?? 'Auto').toString(),
              isM3U8: isHls,
              server: serverName,
              headers: {'Referer': ref, 'User-Agent': _firefoxUa},
            ));
            final rawSubs = (item['subtitles'] is List) ? item['subtitles'] as List : const [];
            for (final sub in rawSubs) {
              if (sub is Map && (sub['src'] ?? '').toString().isNotEmpty) {
                subtitles.add({
                  'lang': (sub['lang'] ?? sub['label'] ?? 'English').toString(),
                  'url': sub['src'].toString(),
                });
              }
            }
          }
        } else if (decoded.startsWith('http') &&
            (RegExp(r'\.(m3u8|mp4)(\?|$)', caseSensitive: false).hasMatch(decoded) ||
                decoded.contains('wixmp.com') ||
                decoded.contains('fast4speed') ||
                decoded.contains('sharepoint'))) {
          streams.add(AnimeDirectStream(
            url: decoded,
            quality: 'Auto',
            isM3U8: decoded.toLowerCase().contains('.m3u8'),
            server: serverName,
            headers: const {'Referer': _allAnimeRef, 'User-Agent': _firefoxUa},
          ));
        }
      } catch (_) {}
    }));

    return AnimeWatchResult(
      provider: '',
      episodeId: '',
      audio: dub ? 'dub' : 'sub',
      streams: streams,
      subtitles: subtitles,
    );
  }

  // ===========================================================================
  // ON-DEVICE ENGINE 2: ANIMEPAHE DIRECT + KWIK UNPACKER (Residential IP + DoH)
  // ===========================================================================
  Future<Map<String, String>?> _paheGet(String path) async {
    for (final host in _paheHosts) {
      final txt = await _smartGetText(
        '$host$path',
        headers: {
          'User-Agent': _chromeUa,
          'Referer': '$host/',
          'Cookie': '__ddg1_=; __ddg2_=;',
          'Accept': 'application/json, text/html, */*',
        },
        timeout: const Duration(seconds: 8),
      );
      if (txt != null && txt.isNotEmpty && !RegExp(r'ddos-guard|just a moment', caseSensitive: false).hasMatch(txt)) {
        return {'host': host, 'body': txt};
      }
    }
    return null;
  }

  Future<List<AnimeDirectStream>> _resolveAnimePaheOnDevice({
    required String animeSession,
    required String epSession,
    required String title,
    required String epNum,
    required bool dub,
  }) async {
    var aSess = animeSession.trim();
    var eSess = epSession.trim();

    if (aSess.isEmpty && title.trim().isNotEmpty) {
      final sRes = await _paheGet('/api?m=search&q=${Uri.encodeQueryComponent(title.trim())}');
      if (sRes == null) return const [];
      try {
        final sj = jsonDecode(sRes['body']!);
        final list = (sj is Map && sj['data'] is List) ? sj['data'] as List : const [];
        if (list.isEmpty || list.first is! Map) return const [];
        aSess = (list.first['session'] ?? '').toString();
      } catch (_) {
        return const [];
      }
    }
    if (aSess.isEmpty) return const [];

    if (eSess.isEmpty) {
      final epInt = int.tryParse(epNum.split('.').first) ?? 1;
      final page = ((epInt - 1) ~/ 30) + 1;
      final rRes = await _paheGet(
        '/api?m=release&id=${Uri.encodeQueryComponent(aSess)}&sort=episode_asc&page=$page',
      );
      if (rRes == null) return const [];
      try {
        final rj = jsonDecode(rRes['body']!);
        final eps = (rj is Map && rj['data'] is List) ? rj['data'] as List : const [];
        Map? hit;
        for (final e in eps) {
          if (e is Map && int.tryParse('${e['episode']}') == epInt) {
            hit = e;
            break;
          }
        }
        hit ??= eps.isNotEmpty && eps.first is Map ? eps.first as Map : null;
        eSess = (hit?['session'] ?? '').toString();
      } catch (_) {
        return const [];
      }
    }
    if (eSess.isEmpty) return const [];

    final playRes = await _paheGet('/play/$aSess/$eSess');
    if (playRes == null) return const [];
    final host = playRes['host']!;
    final html = playRes['body']!;

    final btnRe = RegExp(
      r'data-src="(https://kwik\.[^"]+)"[^>]*data-resolution="(\d+)"[^>]*data-audio="([^"]*)"',
      caseSensitive: false,
    );
    final candidates = <Map<String, String>>[];
    for (final m in btnRe.allMatches(html)) {
      candidates.add({
        'url': m.group(1) ?? '',
        'quality': '${m.group(2) ?? '720'}p',
        'audio': (m.group(3) ?? '').toLowerCase(),
      });
    }
    final filtered = candidates.where((c) => dub ? c['audio'] == 'eng' : c['audio'] != 'eng').toList();
    final chosen = (filtered.isNotEmpty ? filtered : candidates).take(4).toList();

    final streams = <AnimeDirectStream>[];
    await Future.wait(chosen.map((c) async {
      try {
        final kHtml = await _smartGetText(
          c['url']!,
          headers: {'User-Agent': _chromeUa, 'Referer': '$host/'},
          timeout: const Duration(seconds: 8),
        );
        if (kHtml == null || kHtml.isEmpty) return;
        final unpacked = _unpackPacker(kHtml);
        final srcMatch = RegExp(r"source='(https?://[^']+\.m3u8[^']*)'", caseSensitive: false)
                .firstMatch(unpacked) ??
            RegExp(r'''(https?://[^\s'"\\]+\.m3u8[^\s'"\\]*)''', caseSensitive: false)
                .firstMatch(unpacked);
        if (srcMatch != null) {
          streams.add(AnimeDirectStream(
            url: srcMatch.group(1)!,
            quality: c['quality']!,
            isM3U8: true,
            server: 'AnimePahe',
            headers: const {'Referer': 'https://kwik.si/', 'User-Agent': _chromeUa},
          ));
        }
      } catch (_) {}
    }));

    return streams;
  }

  // ===========================================================================
  // ON-DEVICE ENGINE 3: ANIMESALT DIRECT (Tamil/Hindi/Eng)
  // ===========================================================================
  Future<List<AnimeDirectStream>> _resolveAnimeSaltOnDevice(String epUrl) async {
    final uri = Uri.tryParse(epUrl);
    if (uri == null) return const [];
    final origin = '${uri.scheme}://${uri.host}/';
    final html = await _smartGetText(
      epUrl,
      headers: {'User-Agent': _chromeUa, 'Referer': origin},
      timeout: const Duration(seconds: 9),
    );
    if (html == null || html.isEmpty) return const [];

    final streams = <AnimeDirectStream>[];
    for (final m in RegExp(r'''https?://[^\s"'<>\\]+\.m3u8[^\s"'<>\\]*''', caseSensitive: false)
        .allMatches(html)) {
      streams.add(AnimeDirectStream(
        url: m.group(0)!,
        quality: 'Auto',
        isM3U8: true,
        server: 'AnimeSalt',
        headers: {'Referer': origin, 'User-Agent': _chromeUa},
      ));
    }

    final iframes = RegExp(r'<iframe[^>]+(?:data-src|src)="(https?://[^"]+)"', caseSensitive: false)
        .allMatches(html)
        .map((m) => m.group(1) ?? '')
        .where((u) => u.isNotEmpty)
        .take(4)
        .toList();

    await Future.wait(iframes.map((ifr) async {
      try {
        final t = await _smartGetText(
          ifr,
          headers: {'User-Agent': _chromeUa, 'Referer': epUrl},
          timeout: const Duration(seconds: 7),
        );
        if (t == null || t.isEmpty) return;
        final hay = '$t\n${_unpackPacker(t)}';
        for (final m in RegExp(r'''https?://[^\s"'<>\\]+\.(?:m3u8|mp4)[^\s"'<>\\]*''',
                caseSensitive: false)
            .allMatches(hay)
            .take(3)) {
          final u = m.group(0)!;
          streams.add(AnimeDirectStream(
            url: u,
            quality: 'Auto',
            isM3U8: u.toLowerCase().contains('.m3u8'),
            server: 'AnimeSalt',
            headers: {'Referer': ifr, 'User-Agent': _chromeUa},
          ));
        }
      } catch (_) {}
    }));

    return streams;
  }
}
