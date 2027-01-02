import 'dart:convert';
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

  static const String _allAnimeApi = 'https://api.allanime.day/api';
  static const String _allAnimeRef = 'https://allmanga.to/';
  static const String _firefoxUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:121.0) Gecko/20100101 Firefox/121.0';

  String get _baseUrl => ANIME_WORKER_URL.trim().replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> _getJson(String path) async {
    final base = _baseUrl;
    if (base.isEmpty) {
      throw Exception('Anime service is temporarily unavailable.');
    }
    final uri = Uri.parse('$base$path');
    final resp = await http.get(uri, headers: const {
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 22));
    final body = jsonDecode(utf8.decode(resp.bodyBytes));
    if (body is! Map<String, dynamic>) {
      throw Exception('Unable to load anime right now.');
    }
    if (resp.statusCode >= 400 || body['ok'] == false) {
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
    Map<String, dynamic>? raw;
    try {
      final data = await _getJson(
        '/api/app/watch?provider=${Uri.encodeQueryComponent(provider)}'
        '&episodeId=${Uri.encodeQueryComponent(episodeId)}&dub=$dub',
      );
      if (data['data'] is Map) {
        raw = Map<String, dynamic>.from(data['data'] as Map);
      }
    } catch (_) {
      // Fall through to on-device residential IP resolver below
    }

    if (raw != null) {
      final parsed = AnimeWatchResult.fromJson(raw);
      if (parsed.streams.isNotEmpty) {
        return parsed;
      }
    }

    // Automatic On-Device Direct Resolver (uses user's clean Mobile/Wi-Fi IP -> bypasses datacenter NEED_CAPTCHA!)
    String hintShowId = '';
    String hintTitle = '';
    String hintEp = '1';

    final hint = (raw != null && raw['client_resolve'] is Map)
        ? Map<String, dynamic>.from(raw['client_resolve'] as Map)
        : null;

    if (hint != null) {
      hintShowId = (hint['allanime_id'] ?? '').toString();
      hintTitle = (hint['title'] ?? '').toString();
      hintEp = (hint['episode'] ?? '1').toString();
    } else if (episodeId.startsWith('aa::')) {
      final parts = episodeId.split('::');
      if (parts.length >= 3) {
        hintShowId = parts[1];
        hintEp = parts[2];
        if (parts.length >= 4) {
          hintTitle = Uri.decodeComponent(parts[3]);
        }
      }
    } else if (episodeId.startsWith('al::')) {
      final parts = episodeId.split('::');
      if (parts.length >= 4) {
        hintEp = parts[2];
        hintTitle = Uri.decodeComponent(parts[3]);
      }
    }

    final localResult = await _resolveOnDeviceDirect(
      provider: provider,
      episodeId: episodeId,
      showId: hintShowId,
      title: hintTitle,
      epNum: hintEp,
      dub: dub,
    );
    if (localResult != null && localResult.streams.isNotEmpty) {
      return localResult;
    }

    return AnimeWatchResult(
      provider: provider,
      episodeId: episodeId,
      audio: dub ? 'dub' : 'sub',
      streams: const [],
      subtitles: const [],
    );
  }

  // ===========================================================================
  // ON-DEVICE DIRECT STREAM RESOLVER (Residential IP — Bypasses Cloud Captcha!)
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
    final uri = Uri.parse(
      '$_allAnimeApi?variables=${Uri.encodeQueryComponent(jsonEncode(variables))}'
      '&query=${Uri.encodeQueryComponent(query)}',
    );
    try {
      final r = await http.get(uri, headers: const {
        'User-Agent': _firefoxUa,
        'Referer': _allAnimeRef,
        'Accept': 'application/json, */*',
      }).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final j = jsonDecode(utf8.decode(r.bodyBytes));
        if (j is Map<String, dynamic> && j['data'] != null && j['errors'] == null) {
          return j;
        }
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

  Future<AnimeWatchResult?> _resolveOnDeviceDirect({
    required String provider,
    required String episodeId,
    required String showId,
    required String title,
    required String epNum,
    required bool dub,
  }) async {
    try {
      var targetShowId = showId.trim();
      if (targetShowId.isEmpty && title.trim().isNotEmpty) {
        targetShowId = await _searchAllAnimeShowIdDirect(title);
      }
      if (targetShowId.isEmpty) return null;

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
      if (rawSources.isEmpty) return null;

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

      final streams = <AnimeDirectStream>[];
      final subtitles = <Map<String, String>>[];

      await Future.wait(candidates.take(7).map((src) async {
        try {
          var decoded = _decodeAllAnimeHex((src['sourceUrl'] ?? '').toString());
          if (decoded.startsWith('/')) {
            decoded = 'https://allanime.day$decoded';
          }
          final serverName = (src['sourceName'] ?? 'Direct').toString();

          if (decoded.contains('clock.json')) {
            final r = await http.get(Uri.parse(decoded), headers: const {
              'User-Agent': _firefoxUa,
              'Referer': _allAnimeRef,
            }).timeout(const Duration(seconds: 9));
            if (r.statusCode != 200) return;
            final j = jsonDecode(utf8.decode(r.bodyBytes));
            if (j is! Map) return;
            final links = (j['links'] is List) ? j['links'] as List : const [];
            for (final item in links) {
              if (item is! Map) continue;
              final linkUrl = (item['link'] ?? '').toString();
              if (linkUrl.isEmpty) continue;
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
          } else if (RegExp(r'\.(m3u8|mp4)(\?|$)', caseSensitive: false).hasMatch(decoded)) {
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

      final seen = <String>{};
      final unique = streams.where((s) => seen.add(s.url)).toList()
        ..sort((a, b) => (b.isM3U8 ? 1 : 0).compareTo(a.isM3U8 ? 1 : 0));

      return AnimeWatchResult(
        provider: provider,
        episodeId: episodeId,
        audio: dub ? 'dub' : 'sub',
        streams: unique,
        subtitles: subtitles,
      );
    } catch (_) {
      return null;
    }
  }
}
