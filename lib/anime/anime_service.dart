import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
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
        priority: (j['priority'] is int) ? j['priority'] as int : int.tryParse('${j['priority']}') ?? 100,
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

  static const String _prefKey = 'cinevault_anime_worker_url';
  String _cachedBaseUrl = ANIME_WORKER_URL;

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getString(_prefKey) ?? '').trim();
    if (saved.isNotEmpty) {
      _cachedBaseUrl = _cleanUrl(saved);
      return _cachedBaseUrl;
    }
    _cachedBaseUrl = _cleanUrl(ANIME_WORKER_URL);
    return _cachedBaseUrl;
  }

  Future<void> setBaseUrl(String url) async {
    final cleaned = _cleanUrl(url);
    _cachedBaseUrl = cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, cleaned);
  }

  String _cleanUrl(String u) => u.trim().replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> _getJson(String path) async {
    final base = await getBaseUrl();
    if (base.isEmpty || base.contains('PASTE_YOUR_')) {
      throw Exception('Anime Worker URL set pannala! Top-right ⚙️ icon click panni un Worker URL paste pannu.');
    }
    final uri = Uri.parse('$base$path');
    final resp = await http.get(uri, headers: const {
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 22));
    final body = jsonDecode(utf8.decode(resp.bodyBytes));
    if (body is! Map<String, dynamic>) {
      throw Exception('Invalid JSON from Anime Worker');
    }
    if (resp.statusCode >= 400 || body['ok'] == false) {
      throw Exception((body['error'] ?? 'HTTP ${resp.statusCode}').toString());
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
    if (raw is! Map) throw Exception('Anime info empty');
    return AnimeDetailInfo.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<AnimeWatchResult> fetchWatch(
    String provider,
    String episodeId, {
    bool dub = false,
  }) async {
    final data = await _getJson(
      '/api/app/watch?provider=${Uri.encodeQueryComponent(provider)}'
      '&episodeId=${Uri.encodeQueryComponent(episodeId)}&dub=$dub',
    );
    final raw = data['data'];
    if (raw is! Map) throw Exception('No stream sources returned');
    return AnimeWatchResult.fromJson(Map<String, dynamic>.from(raw));
  }
}
