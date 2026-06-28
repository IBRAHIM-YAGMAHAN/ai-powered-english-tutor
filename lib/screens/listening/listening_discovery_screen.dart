import 'package:flutter/material.dart';
import '../../services/gemini_service.dart';
import '../../services/audio_server.dart';
import '../../models/podcast_material_model.dart';

// Sayfalar
import 'music_player_screen.dart';
import 'podcast_player_screen.dart';
import 'music_history_screen.dart';
import 'podcast_history_screen.dart';

class ListeningDiscoveryScreen extends StatefulWidget {
  final bool isMusic;
  const ListeningDiscoveryScreen({super.key, required this.isMusic});

  @override
  State<ListeningDiscoveryScreen> createState() => _ListeningDiscoveryScreenState();
}

class _ListeningDiscoveryScreenState extends State<ListeningDiscoveryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _describeController = TextEditingController();
  final GeminiService _geminiService = GeminiService();
  final AudioService _audioService = AudioService();

  List<VideoSearchResult> _videoResults = [];
  List<PodcastSearchResult> _podcastResults = [];

  bool _isSearching = false;
  bool _showResults = false;

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _showResults = true;
    });

    try {
      if (widget.isMusic) {
        final results = await _audioService.searchVideos(query);
        if (!mounted) return;
        setState(() {
          _videoResults = results;
          _podcastResults = [];
          _isSearching = false;
        });
      } else {
        final results = await PodcastMaterialModel().searchPodcasts(query);
        if (!mounted) return;
        setState(() {
          _podcastResults = results;
          _videoResults = [];
          _isSearching = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSearching = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    }
  }

  Future<void> _recommendAndSearch() async {
    final description = _describeController.text.trim();
    if (description.isEmpty) return;

    setState(() => _isSearching = true);
    try {
      final recommendation = await _geminiService.recommendContent(description);
      if (recommendation != null && recommendation.trim().isNotEmpty) {
        _searchController.text = recommendation.trim();
        await _performSearch();
      } else {
        if (!mounted) return;
        setState(() => _isSearching = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.purple.shade50,
      appBar: AppBar(
        title: Text(widget.isMusic ? "Müzik Keşfet" : "Podcast Keşfet"),
        backgroundColor: Colors.purple.shade100,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: "Geçmiş",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => widget.isMusic
                      ? const MusicHistoryScreen()
                      : const PodcastHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: widget.isMusic ? "Şarkı ara..." : "Podcast ara...",
                    suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _performSearch),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onSubmitted: (_) => _performSearch(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _describeController,
                  decoration: InputDecoration(
                    hintText: "Nasıl bir şey dinlemek istersin? (Örn: Enerjik pop)",
                    suffixIcon: IconButton(icon: const Icon(Icons.auto_awesome), onPressed: _recommendAndSearch),
                    filled: true,
                    fillColor: Colors.purple.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),

          // Sonuç Listesi
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: widget.isMusic ? _videoResults.length : _podcastResults.length,
              itemBuilder: (context, index) {
                if (widget.isMusic) {
                  final video = _videoResults[index];
                  return Card(
                    child: ListTile(
                      leading: Image.network(video.thumbnail ?? "", width: 60, fit: BoxFit.cover),
                      title: Text(video.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(video.channel ?? ""),
                      trailing: const Icon(Icons.play_circle_filled, color: Colors.purple, size: 30),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => MusicPlayerScreen(videoUrl: video.url, videoTitle: video.title),
                        ));
                      },
                    ),
                  );
                } else {
                  final podcast = _podcastResults[index];
                  return Card(
                    child: ListTile(
                      leading: Image.network(podcast.artworkUrl, width: 60, fit: BoxFit.cover),
                      title: Text(podcast.collectionName, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(podcast.artistName),
                      trailing: const Icon(Icons.podcasts, color: Colors.purple, size: 30),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => PodcastPlayerScreen(podcast: podcast),
                        ));
                      },
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}