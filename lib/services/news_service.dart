import 'dart:convert';
import 'package:http/http.dart' as http;

class NewsArticle {
  final String title;
  final String? description;
  final String? content;
  final String? imageUrl;
  final String? source;
  final String? url;
  final DateTime? publishedAt;

  NewsArticle({
    required this.title,
    this.description,
    this.content,
    this.imageUrl,
    this.source,
    this.url,
    this.publishedAt,
  });

  factory NewsArticle.fromGNews(Map<String, dynamic> json){
    return NewsArticle(
      title: json['title'] ?? 'No title',
      description: json['description'],
      content: json['content'],
      imageUrl: json['image'],
      url: json['url'],
      publishedAt: json['publishedAt'] !=null ? DateTime.tryParse(json['publishedAt']):null,
      source: (json['source'] is Map) ? (json['source']['name'].toString()) :null,
    );
  }
  String get bestText{
    //GNews bazen content kısa olur, yoksa description'a düşmuss
    return (content != null && content!.trim().isNotEmpty)
        ? content!
        : (description ?? "");
  }
}

class NewsService {
  static const String _gnewsToken = '353f687753917062cfdd4fc52ed3609c';

  Future<List<NewsArticle>> fetchTopHeadlines({int max =10}) async{
    final uri = Uri.parse(
      "https://gnews.io/api/v4/top-headlines?lang=en&max=$max&token=$_gnewsToken",
    );
    final res = await http.get(uri);
    if(res.statusCode != 200){
      throw Exception("GNews error: ${res.statusCode} ${res.body}");
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final articles = (data['articles'] as List?) ?? [];
    return articles.map((e) => NewsArticle.fromGNews(e as Map<String, dynamic>)).toList();
  }

}