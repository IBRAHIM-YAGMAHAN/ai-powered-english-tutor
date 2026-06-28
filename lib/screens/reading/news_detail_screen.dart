import 'package:flutter/material.dart';
import '../../services/gemini_service.dart';
import '../../services/news_service.dart'; // NewsArticle sınıfının olduğu yer
// ✅ YENİ WIDGET'I ÇAĞIRIYORUZ
import '../../widgets/selectable_vocab_text.dart';

class NewsDetailScreen extends StatefulWidget {
  final NewsArticle article;
  const NewsDetailScreen({super.key, required this.article});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  final _gemini = GeminiService();

  String _currentText = "";
  bool _loading = false;

  // Basit önbellek: Aynı seviyeyi tekrar tekrar AI'ya sormasın diye
  final Map<String, String> _levelCache = {};

  @override
  void initState() {
    super.initState();
    // İlk açılışta en iyi metni (veya açıklamayı) göster
    _currentText = widget.article.bestText;
    if (_currentText.trim().isEmpty) {
      _currentText = widget.article.description ?? "No content.";
    }
  }

  // AI ile metni yeniden yazma (Rewrite)
  Future<void> _rewrite(String level) async {
    final original = widget.article.bestText.trim();
    if (original.isEmpty) return;

    // Eğer daha önce bu seviyeye çevirdiysek hafızadan getir
    if (_levelCache.containsKey(level)) {
      setState(() => _currentText = _levelCache[level]!);
      return;
    }

    setState(() => _loading = true);

    // Gemini Servisine istek at
    final rewritten = await _gemini.rewriteNewsToLevel(level: level, originalText: original);

    setState(() => _loading = false);

    if (rewritten != null && rewritten.trim().isNotEmpty) {
      _levelCache[level] = rewritten; // Hafızaya at
      setState(() => _currentText = rewritten);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("AI cevap veremedi.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final levels = const ["A1", "A2", "B1", "B2", "C1"];

    return Scaffold(
      appBar: AppBar(
        title: const Text("News"),
        backgroundColor: Colors.purple.shade100,
      ),
      body: Column(
        children: [
          // ÜST KISIM: Seviye Butonları
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (final lv in levels)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(
                      onPressed: _loading ? null : () => _rewrite(lv),
                      child: Text(lv),
                    ),
                  ),
                // Orijinale dönme butonu
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() => _currentText = widget.article.bestText),
                  child: const Text("Original"),
                )
              ],
            ),
          ),

          if (_loading) const LinearProgressIndicator(color: Colors.purple),

          // ORTA KISIM: Metin (Artık SelectableVocabText kullanıyor)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),

              // 🔥 İŞTE BURASI DEĞİŞTİ:
              child: SelectableVocabText(
                content: _currentText,
                sourceTitle: widget.article.title,
                sourceType: 'news',
                // Eğer orijinal metindeyse 'Original', değilse seçilen seviyeyi yazabiliriz
                // Şimdilik basitçe 'News Article' veya AI ile çevrildiyse seviye bilgisi tutulabilir
                sourceLevel: 'AI Adapted',
              ),
            ),
          ),
        ],
      ),
    );
  }
}