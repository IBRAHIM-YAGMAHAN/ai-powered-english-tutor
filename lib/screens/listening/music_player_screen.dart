import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../services/gemini_service.dart';
import '../../services/music_history_service.dart';

class MusicPlayerScreen extends StatefulWidget {
  final String videoUrl;
  final String videoTitle;

  const MusicPlayerScreen({super.key, required this.videoUrl, required this.videoTitle});

  @override
  State<MusicPlayerScreen> createState() => _MusicPlayerScreenState();
}

class _MusicPlayerScreenState extends State<MusicPlayerScreen> {
  final GeminiService _geminiService = GeminiService();
  final MusicHistoryService _historyService = MusicHistoryService();
  late final WebViewController _controller;

  bool _isLoading = true;

  // Lyrics verileri
  String? _gappedLyrics;
  String? _answers;
  List<TextEditingController> _textControllers = [];
  bool _lyricsLoading = true;

  @override
  void initState() {
    super.initState();
    _initWebView();
    _prepareLyrics();
  }

  void _initWebView() {
    String initialUrl;

    if (widget.videoUrl.isNotEmpty) {
      final videoId = _extractVideoId(widget.videoUrl);
      if (videoId != null) {
        // autoplay=1 ekle
        initialUrl = 'https://m.youtube.com/watch?v=$videoId&autoplay=1';
      } else {
        initialUrl = 'https://m.youtube.com/results?search_query=${Uri.encodeComponent(widget.videoTitle)}';
      }
    } else {
      initialUrl = 'https://m.youtube.com/results?search_query=${Uri.encodeComponent(widget.videoTitle)}';
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 10; SM-G975F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (url) {
            if (mounted) {
              setState(() => _isLoading = false);
            }
          },
          onWebResourceError: (error) {
            debugPrint("WebView Error: ${error.description}");
          },
          onNavigationRequest: (request) {
            final url = request.url;
            if (!url.contains('youtube.com') && !url.contains('youtu.be') && !url.contains('google.com')) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(initialUrl));
  }

  String? _extractVideoId(String url) {
    RegExp regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    );

    Match? match = regExp.firstMatch(url);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }

    if (url.length == 11 && !url.contains('/')) {
      return url;
    }

    return null;
  }

  Future<void> _prepareLyrics() async {
    try {
      final gappedText = await _geminiService.getMusicLyricsWithGaps(widget.videoTitle);

      if (gappedText != null && mounted) {
        setState(() {
          final parts = gappedText.split('Answers:');
          _gappedLyrics = parts[0].trim();
          _answers = parts.length > 1 ? parts[1].trim() : null;
          final blankCount = '_____'.allMatches(_gappedLyrics!).length;
          _textControllers = List.generate(blankCount, (_) => TextEditingController());
          _lyricsLoading = false;
        });
      } else {
        if (mounted) setState(() => _lyricsLoading = false);
      }
    } catch (e) {
      debugPrint("Lyrics hatası: $e");
      if (mounted) setState(() => _lyricsLoading = false);
    }
  }

  void _checkAnswers() {
    if (_answers == null || _textControllers.isEmpty) return;

    final correctAnswers = _answers!
        .split(',')
        .map((a) => a.trim().toLowerCase())
        .toList();

    int correct = 0;
    for (int i = 0; i < _textControllers.length && i < correctAnswers.length; i++) {
      if (_textControllers[i].text.trim().toLowerCase() == correctAnswers[i]) {
        correct++;
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              correct == _textControllers.length ? Icons.emoji_events : Icons.stars,
              color: correct == _textControllers.length ? Colors.amber : Colors.purple,
            ),
            const SizedBox(width: 8),
            const Text("Sonuç"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "$correct / ${_textControllers.length}",
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: correct == _textControllers.length ? Colors.green : Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              correct == _textControllers.length
                  ? "Mükemmel! 🎉"
                  : correct > 0
                  ? "İyi gidiyorsun! 👍"
                  : "Tekrar dene! 💪",
              style: const TextStyle(fontSize: 18),
            ),
            if (_answers != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Doğru cevaplar:\n$_answers",
                  style: TextStyle(color: Colors.grey.shade700),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              for (var c in _textControllers) {
                c.clear();
              }
              Navigator.pop(ctx);
            },
            child: const Text("Tekrar Dene"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
            child: const Text("Tamam", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _saveProgress() async {
    if (_answers == null || _textControllers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Kaydedilecek veri yok"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Cevapları hesapla
    final correctAnswers = _answers!
        .split(',')
        .map((a) => a.trim())
        .toList();

    final userAnswers = _textControllers.map((c) => c.text.trim()).toList();

    int score = 0;
    for (int i = 0; i < userAnswers.length && i < correctAnswers.length; i++) {
      if (userAnswers[i].toLowerCase() == correctAnswers[i].toLowerCase()) {
        score++;
      }
    }

    try {
      await _historyService.saveQuizResult(
        songTitle: widget.videoTitle,
        songUrl: widget.videoUrl,
        lyrics: _gappedLyrics ?? '',
        answers: correctAnswers,
        userAnswers: userAnswers,
        score: score,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check, color: Colors.white),
                const SizedBox(width: 8),
                Text("Kaydedildi! Skor: $score/${correctAnswers.length}"),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Hata: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    for (var c in _textControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.videoTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: Colors.purple.shade100,
      ),
      body: Column(
        children: [
          // ===== YOUTUBE PLAYER =====
          Container(
            height: 220,
            color: Colors.black,
            child: Stack(
              children: [
                WebViewWidget(controller: _controller),

                // Loading
                if (_isLoading)
                  Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Colors.red),
                          SizedBox(height: 12),
                          Text("Yükleniyor...", style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _buildLyricsSection(),
          ),
        ],
      ),
    );
  }

  Widget _buildLyricsSection() {
    if (_lyricsLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.purple),
            SizedBox(height: 16),
            Text("Şarkı sözleri hazırlanıyor..."),
          ],
        ),
      );
    }

    if (_gappedLyrics == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_off, size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text("Şarkı sözleri bulunamadı", style: TextStyle(color: Colors.grey.shade500)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() => _lyricsLoading = true);
                _prepareLyrics();
              },
              icon: const Icon(Icons.refresh),
              label: const Text("Tekrar Dene"),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.edit_note, color: Colors.purple, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "Boşlukları Doldur",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Şarkı sözleri
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _buildLyricsWidgets(),
            ),
          ),

          const SizedBox(height: 20),

          // Butonlar
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _saveProgress,
                  icon: const Icon(Icons.save),
                  label: const Text("Kaydet"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<Widget> _buildLyricsWidgets() {
    final widgets = <Widget>[];

    // Satırlara ayır
    final lines = _gappedLyrics!.split('\n');
    int blankIndex = 0;

    for (var line in lines) {
      if (line.trim().isEmpty) continue;

      final lineWidgets = <Widget>[];
      final parts = line.split('_____');

      for (int i = 0; i < parts.length; i++) {
        // Metin kısmı
        if (parts[i].isNotEmpty) {
          lineWidgets.add(
            Text(
              parts[i],
              style: const TextStyle(fontSize: 16),
            ),
          );
        }

        // Boşluk (son parçadan sonra ekleme)
        if (i < parts.length - 1 && blankIndex < _textControllers.length) {
          final idx = blankIndex;
          final controller = _textControllers[idx];
          blankIndex++;

          lineWidgets.add(
            GestureDetector(
              onTap: () => _showInputDialog(idx),
              child: Container(
                constraints: const BoxConstraints(minWidth: 50),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: controller.text.isEmpty ? Colors.purple : Colors.green,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  controller.text.isEmpty ? "---" : controller.text,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: controller.text.isEmpty ? Colors.purple : Colors.green.shade700,
                  ),
                ),
              ),
            ),
          );
        }
      }

      // Her satırı ekle
      if (lineWidgets.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: lineWidgets,
            ),
          ),
        );
      }
    }

    return widgets;
  }

  void _showInputDialog(int index) {
    final tempController = TextEditingController(text: _textControllers[index].text);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(20),
        content: TextField(
          controller: tempController,
          autofocus: true,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            hintText: "Kelimeyi yaz...",
            hintStyle: TextStyle(color: Colors.grey.shade400),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.purple, width: 2),
            ),
          ),
          onSubmitted: (value) {
            setState(() => _textControllers[index].text = value.trim());
            Navigator.pop(ctx);
          },
        ),
      ),
    );
  }
}