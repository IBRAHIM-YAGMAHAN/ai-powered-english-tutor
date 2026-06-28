import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class PodcastMaterialModel {
  /// iTunes Search API ile podcast arama
  Future<List<PodcastSearchResult>> searchPodcasts(String query, {int limit = 20}) async {
    final url = Uri.parse(
      "https://itunes.apple.com/search?term=${Uri.encodeComponent(query)}&media=podcast&limit=$limit",
    );

    final res = await http.get(url);
    if (res.statusCode != 200) {
      throw Exception("Podcast arama başarısız (${res.statusCode})");
    }

    final data = json.decode(res.body) as Map<String, dynamic>;
    final results = (data["results"] as List<dynamic>)
        .map((e) => PodcastSearchResult.fromJson(e as Map<String, dynamic>))
        .where((p) => p.feedUrl.isNotEmpty) // feedUrl yoksa episode çekemeyiz
        .toList();

    return results;
  }

  /// RSS feed’den episode listesi çek
  Future<List<PodcastEpisode>> fetchEpisodes(String feedUrl) async {
    final url = Uri.parse(feedUrl);
    final res = await http.get(url);

    if (res.statusCode != 200) {
      throw Exception("RSS alınamadı (${res.statusCode})");
    }

    final doc = XmlDocument.parse(res.body);

    // RSS item'ları
    final items = doc.findAllElements('item');

    final episodes = <PodcastEpisode>[];
    for (final item in items) {
      final title = _textOf(item, 'title');
      final pubDate = _textOf(item, 'pubDate');

      // enclosure url = audio
      final enclosure = item.findElements('enclosure').isNotEmpty ? item.findElements('enclosure').first : null;
      final audioUrl = enclosure?.getAttribute('url') ?? '';

      // bazı RSS’lerde description/html karması olur, burada basit alıyoruz
      final description = _textOf(item, 'description');

      if (title.isEmpty || audioUrl.isEmpty) continue;

      episodes.add(
        PodcastEpisode(
          title: title,
          audioUrl: audioUrl,
          description: description,
          pubDate: pubDate,
        ),
      );
    }

    return episodes;
  }

  String _textOf(XmlElement parent, String tag) {
    final el = parent.findElements(tag);
    if (el.isEmpty) return '';
    return el.first.innerText.trim();
  }
}

class PodcastSearchResult {
  final String collectionName;
  final String artistName;
  final String artworkUrl;
  final String feedUrl;

  PodcastSearchResult({
    required this.collectionName,
    required this.artistName,
    required this.artworkUrl,
    required this.feedUrl,
  });

  factory PodcastSearchResult.fromJson(Map<String, dynamic> json) {
    return PodcastSearchResult(
      collectionName: (json['collectionName'] ?? '').toString(),
      artistName: (json['artistName'] ?? '').toString(),
      artworkUrl: (json['artworkUrl100'] ?? json['artworkUrl60'] ?? '').toString(),
      feedUrl: (json['feedUrl'] ?? '').toString(),
    );
  }
}

class PodcastEpisode {
  final String title;
  final String audioUrl;
  final String description;
  final String pubDate;

  PodcastEpisode({
    required this.title,
    required this.audioUrl,
    required this.description,
    required this.pubDate,
  });
}
