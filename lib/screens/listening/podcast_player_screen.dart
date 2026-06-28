import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:convert';
import '../../services/podcast_history_service.dart';
import '../../services/gemini_service.dart';
import '../../models/podcast_material_model.dart';


class PodcastPlayerScreen extends StatefulWidget {
  final PodcastSearchResult podcast;
  const PodcastPlayerScreen({super.key, required this.podcast});

  @override
  State<PodcastPlayerScreen> createState() => _PodcastPlayerScreenState();
}

class _PodcastPlayerScreenState extends State<PodcastPlayerScreen> {
  final PodcastMaterialModel _service = PodcastMaterialModel();
  final GeminiService _geminiService = GeminiService();
  final PodcastHistoryService _historyService = PodcastHistoryService();
  final AudioPlayer _player = AudioPlayer();

  bool _loading = true;
  String? _error;
  List<PodcastEpisode> _episodes = [];

  int? _currentIndex;
  bool _isQuizLoading = false;

  // Quiz Verileri
  List<Map<String, dynamic>> _quizQuestions = [];
  List<int?> _userAnswers = [];
  bool _quizSubmitted = false;

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
  }

  Future<void> _loadEpisodes() async {
    try {
      setState(() { _loading = true; _error = null; });
      final eps = await _service.fetchEpisodes(widget.podcast.feedUrl);
      if (!mounted) return;
      setState(() { _episodes = eps; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = "$e"; _loading = false; });
    }
  }

  Future<void> _playEpisode(int index) async {
    final ep = _episodes[index];
    try {
      setState(() {
        _currentIndex = index;
        _quizQuestions = [];
        _userAnswers = [];
        _quizSubmitted = false;
      });
      await _player.setUrl(ep.audioUrl);
      await _player.play();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    }
  }

  Future<void> _generateQuiz() async {
    if (_currentIndex == null) return;

    final episodeTitle = _episodes[_currentIndex!].title;

    setState(() {
      _isQuizLoading = true;
      _quizSubmitted = false;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _buildQuizSheet(),
    );

    final questionsJson = await _geminiService.generatePodcastQuestions(episodeTitle);

    if (questionsJson != null) {
      try {
        String cleaned = questionsJson.replaceAll('```json', '').replaceAll('```', '').trim();
        final List<dynamic> parsed = json.decode(cleaned);

        setState(() {
          _quizQuestions = parsed.map((q) => {
            'question': q['question'],
            'options': List<String>.from(q['options']),
            'answer': q['answer'],
          }).cast<Map<String, dynamic>>().toList();

          _userAnswers = List.filled(_quizQuestions.length, null);
          _isQuizLoading = false;
        });

        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (ctx) => _buildQuizSheet(),
          );
        }
      } catch (e) {
        print("Quiz Hata: $e");
        setState(() => _isQuizLoading = false);
        if (mounted) Navigator.pop(context);
      }
    } else {
      setState(() => _isQuizLoading = false);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.purple.shade50,
      appBar: AppBar(
        title: Text(widget.podcast.collectionName),
        backgroundColor: Colors.purple.shade100,
      ),
      body: Column(
        children: [
          _header(widget.podcast),
          const SizedBox(height: 8),
          _playerControls(),
          const Divider(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _episodes.isEmpty
                ? const Center(child: Text("Bölüm bulunamadı"))
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _episodes.length,
              itemBuilder: (context, index) {
                final ep = _episodes[index];
                final isCurrent = _currentIndex == index;
                return Card(
                  color: isCurrent ? Colors.purple.shade100 : Colors.white,
                  child: ListTile(
                    leading: Icon(isCurrent ? Icons.equalizer : Icons.podcasts, color: Colors.purple),
                    title: Text(ep.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.play_arrow),
                      onPressed: () => _playEpisode(index),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerControls() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.purple.shade100,
      child: Column(
        children: [
          StreamBuilder<Duration>(
            stream: _player.positionStream,
            builder: (context, snapshot) {
              final pos = snapshot.data ?? Duration.zero;
              final dur = _player.duration ?? Duration.zero;
              final maxMs = dur.inMilliseconds == 0 ? 1 : dur.inMilliseconds;
              return Column(
                children: [
                  Slider(
                    value: pos.inMilliseconds.clamp(0, maxMs).toDouble(),
                    min: 0, max: maxMs.toDouble(),
                    onChanged: (v) => _player.seek(Duration(milliseconds: v.toInt())),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text(_fmt(pos)), Text(_fmt(dur))],
                    ),
                  ),
                ],
              );
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(icon: const Icon(Icons.replay_10), onPressed: () => _player.seek(_player.position - const Duration(seconds: 10))),
              // ✅ StreamBuilder ile play/pause durumunu dinle
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, snapshot) {
                  final playerState = snapshot.data;
                  final isPlaying = playerState?.playing ?? false;

                  return CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.purple,
                    child: IconButton(
                      color: Colors.white,
                      iconSize: 30,
                      icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                      onPressed: () => isPlaying ? _player.pause() : _player.play(),
                    ),
                  );
                },
              ),
              IconButton(icon: const Icon(Icons.forward_10), onPressed: () => _player.seek(_player.position + const Duration(seconds: 10))),
            ],
          ),
          if (_currentIndex != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ElevatedButton.icon(
                onPressed: _generateQuiz,
                icon: const Icon(Icons.quiz),
                label: const Text("Bu Bölümle İlgili Quiz Yap"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuizSheet() {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) {
        return StatefulBuilder(
            builder: (context, setStateSheet) {
              return Container(
                decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                padding: const EdgeInsets.all(16),
                child: _isQuizLoading
                    ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    CircularProgressIndicator(),
                    SizedBox(height: 20),
                    Text("Yapay zeka soruları hazırlıyor...")
                  ],
                )
                    : _quizQuestions.isEmpty
                    ? const Center(child: Text("Soru oluşturulamadı."))
                    : Column(
                  children: [
                    Text("Quiz: ${_episodes[_currentIndex!].title}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const Divider(),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: _quizQuestions.length,
                        itemBuilder: (ctx, index) {
                          final q = _quizQuestions[index];
                          final correctIndex = q['answer'];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("${index + 1}. ${q['question']}",
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 8),
                                  ...List.generate(q['options'].length, (optIndex) {
                                    Color? tileColor;
                                    Color? textColor;

                                    // Renklendirme mantığı sadece burada olmalı
                                    if (_quizSubmitted) {
                                      if (optIndex == correctIndex) {
                                        tileColor = Colors.green.shade100;
                                        textColor = Colors.green.shade900;
                                      } else if (optIndex == _userAnswers[index] &&
                                          _userAnswers[index] != correctIndex) {
                                        tileColor = Colors.red.shade100;
                                        textColor = Colors.red.shade900;
                                      }
                                    }

                                    return Container(
                                      color: tileColor,
                                      margin: const EdgeInsets.only(bottom: 4),
                                      child: RadioListTile<int>(
                                        title: Text(q['options'][optIndex],
                                            style: TextStyle(color: textColor ?? Colors.black)),
                                        value: optIndex,
                                        groupValue: _userAnswers[index],
                                        activeColor: Colors.purple,
                                        onChanged: _quizSubmitted
                                            ? null
                                            : (val) {
                                          // Hem ana state'i hem sheet state'i güncelle
                                          setState(() => _userAnswers[index] = val);
                                          setStateSheet(() {});
                                        },
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () async {
                        if (_quizSubmitted) {
                          Navigator.pop(context);
                          return;
                        }

                        // Cevap kontrolü
                        int correct = 0;
                        for (int i = 0; i < _quizQuestions.length; i++) {
                          if (_userAnswers[i] == _quizQuestions[i]['answer']) correct++;
                        }

                        setState(() => _quizSubmitted = true);
                        setStateSheet(() {}); // Sheet'i yeniden çiz (renkler için)

                        try {
                          await _historyService.saveQuizResult(
                              podcastUrl: widget.podcast.feedUrl,
                              podcastTitle: _episodes[_currentIndex!].title,
                              podcastImage: widget.podcast.artworkUrl,
                              questions: _quizQuestions,
                              userAnswers: _userAnswers,
                              score: correct);

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  "Sonuç: $correct / ${_quizQuestions.length} - Kaydedildi!"),
                              backgroundColor: Colors.green,
                            ));
                          }
                        } catch (e) {
                          print("Hata: $e");
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          backgroundColor: _quizSubmitted ? Colors.grey : Colors.purple,
                          foregroundColor: Colors.white),
                      child: Text(_quizSubmitted ? "Kapat" : "Bitir ve Kontrol Et",
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
              );
            });
      },
    );
  }

  Widget _header(PodcastSearchResult p) {
    return ListTile(
      contentPadding: const EdgeInsets.all(16),
      leading: Image.network(p.artworkUrl, width: 70, fit: BoxFit.cover),
      title: Text(p.collectionName, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(p.artistName),
    );
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inMinutes)}:${two(d.inSeconds % 60)}";
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}