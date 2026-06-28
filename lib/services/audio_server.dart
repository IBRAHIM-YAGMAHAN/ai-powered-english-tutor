import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class AudioService {
  // YoutubeExplode kütüphanesini başlatıyoruz
  final YoutubeExplode _yt = YoutubeExplode();

  // Artık backendBaseUrl'e ihtiyacımız yok, o yüzden sildik.

  /// Arama yap ve liste döndür (Sunucuya sormadan, direkt YouTube'dan)
  Future<List<VideoSearchResult>> searchVideos(String query, {int maxResults = 10}) async {
    try {
      // YouTube üzerinde arama yap
      var searchList = await _yt.search.search(query);

      // Gelen sonuçları senin kullandığın listeye çeviriyoruz
      // (maxResults kadarını alıyoruz)
      return searchList.take(maxResults).map((video) {
        return VideoSearchResult(
          id: video.id.value,
          title: video.title,
          url: video.url,
          thumbnail: video.thumbnails.lowResUrl,
          duration: video.duration?.inSeconds, // Saniye cinsinden
          channel: video.author,
          viewCount: video.engagement.viewCount,
        );
      }).toList();

    } catch (e) {
      print("Arama Hatası: $e");
      return []; // Hata olursa boş liste dön, uygulama çökmesin
    }
  }

  /// Videonun ses dosyasını bul (Stream URL)
  Future<String?> getAudioStreamUrl(String videoId) async {
    try {
      // 1. Videonun detaylarına eriş (Manifest)
      var manifest = await _yt.videos.streamsClient.getManifest(videoId);

      // 2. Sadece ses içeren, en yüksek kalitedeki dosyayı seç
      var audioStreamInfo = manifest.audioOnly.withHighestBitrate();

      // 3. Bu URL'i döndür (Player bunu çalacak)
      return audioStreamInfo.url.toString();

    } catch (e) {
      print("Ses Linki Alma Hatası: $e");
      return null;
    }
  }

  // İşimiz bitince kapatmak için
  void dispose() {
    _yt.close();
  }
}

// --- Senin Model Sınıfın (Burası aynı kalabilir, dokunmana gerek yok) ---
class VideoSearchResult {
  final String id;
  final String title;
  final String url;
  final String? thumbnail;
  final int? duration;
  final String? channel;
  final int? viewCount;

  VideoSearchResult({
    required this.id,
    required this.title,
    required this.url,
    this.thumbnail,
    this.duration,
    this.channel,
    this.viewCount,
  });

  // Backend'den veri gelmediği için fromJson'a artık pek ihtiyacın yok
  // ama kodun bozulmaması için durabilir.
  factory VideoSearchResult.fromJson(Map<String, dynamic> json) {
    return VideoSearchResult(
      id: json['id'] ?? '',
      title: json['title'] ?? 'Unknown',
      url: json['url'] ?? '',
      thumbnail: json['thumbnail'],
      duration: json['duration'],
      channel: json['channel'],
      viewCount: json['viewCount'],
    );
  }

  String get formattedDuration {
    if (duration == null) return '';
    final minutes = duration! ~/ 60;
    final seconds = duration! % 60;
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }
}