import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class MusicHistoryScreen extends StatelessWidget {
  const MusicHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.purple.shade50,
      appBar: AppBar(
        title: const Text("Müzik Geçmişim"),
        backgroundColor: Colors.purple.shade100,
      ),
      body: user == null
          ? const Center(child: Text("Lütfen giriş yapın."))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('listening_history')
            .orderBy('lastUpdated', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // HATA VE YÜKLENİYOR DURUMLARI
          if (snapshot.hasError) {
            return Center(child: Text("Hata: ${snapshot.error}"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // SADECE 'music' TÜRÜNDEKİLERİ FİLTRELE
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['type'] == 'music';
          }).toList();

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.music_off, size: 60, color: Colors.grey.shade400),
                  const SizedBox(height: 10),
                  Text(
                    "Henüz müzik quizi çözülmedi.",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final attempts = data['attempts'] as List<dynamic>?;

              if (attempts == null || attempts.isEmpty) {
                return const SizedBox.shrink();
              }

              final lastAttempt = attempts.last as Map<String, dynamic>;
              final score = lastAttempt['score'] ?? 0;
              final total = lastAttempt['totalQuestions'] ?? 1;

              // Tarih Formatlama
              Timestamp? ts = lastAttempt['date'];
              String dateStr = ts != null
                  ? DateFormat('dd MMM, HH:mm').format(ts.toDate())
                  : "Tarih yok";

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.music_note, color: Colors.purple, size: 30),
                  ),
                  title: Text(
                    data['title'] ?? 'Bilinmeyen Şarkı',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        dateStr,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${attempts.length}. Deneme",
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                        ),
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: score == total
                            ? Colors.green.shade100
                            : Colors.orange.shade100,
                        child: Text(
                          "$score",
                          style: TextStyle(
                            color: score == total
                                ? Colors.green.shade800
                                : Colors.orange.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text("/$total", style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                  onTap: () => _showMusicDetails(context, data, attempts),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showMusicDetails(
      BuildContext context, Map<String, dynamic> data, List<dynamic> attempts) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _MusicDetailSheet(
          title: data['title'] ?? 'Şarkı Detayları',
          attempts: attempts,
          initialAttemptIndex: attempts.length - 1,
        );
      },
    );
  }
}

class _MusicDetailSheet extends StatefulWidget {
  final String title;
  final List<dynamic> attempts;
  final int initialAttemptIndex;

  const _MusicDetailSheet({
    required this.title,
    required this.attempts,
    required this.initialAttemptIndex,
  });

  @override
  State<_MusicDetailSheet> createState() => _MusicDetailSheetState();
}

class _MusicDetailSheetState extends State<_MusicDetailSheet> {
  late int _selectedAttemptIndex;

  @override
  void initState() {
    super.initState();
    _selectedAttemptIndex = widget.initialAttemptIndex;
  }

  @override
  Widget build(BuildContext context) {
    // Seçili denemeyi al
    final attempt = widget.attempts[_selectedAttemptIndex] as Map<String, dynamic>;

    // 1. Lyrics veritabanında attempt içinde duruyor
    final String fullText = attempt['lyrics'] ?? "Şarkı sözü bulunamadı.";
    final userAnswers = (attempt['userAnswers'] as List<dynamic>?)?.cast<String>() ?? [];
    final correctAnswers = (attempt['answers'] as List<dynamic>?)?.cast<String>() ?? [];

    final score = attempt['score'] ?? 0;
    // Toplam soru sayısı cevap anahtarı uzunluğudur
    final total = correctAnswers.length;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Text(
                      widget.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          score == total ? Icons.emoji_events : Icons.music_note,
                          color: score == total ? Colors.amber : Colors.purple,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "$score / $total",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: score == total ? Colors.green.shade700 : Colors.purple.shade700,
                          ),
                        ),
                      ],
                    ),
                    // Deneme  (Birden fazla varsa)
                    if (widget.attempts.length > 1) ...[
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(widget.attempts.length, (index) {
                            final isSelected = index == _selectedAttemptIndex;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text("${index + 1}. Deneme"),
                                selected: isSelected,
                                onSelected: (selected) {
                                  if (selected) setState(() => _selectedAttemptIndex = index);
                                },
                                selectedColor: Colors.purple.shade200,
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller,
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.shade200,
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      border: Border.all(color: Colors.purple.shade100),
                    ),
                    // List yerine Metin Oluşturucu fonksiyonu çağırıyoruz
                    child: _buildLyricsWithGaps(fullText, userAnswers, correctAnswers),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("Kapat", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Metni boşluklara göre parçalayıp cevapları yerleştiren fonksiyon
  Widget _buildLyricsWithGaps(String fullText, List<String> userAnswers, List<String> correctAnswers) {
    // Regex: 2 veya daha fazla alt tireyi bulur (___, ______, ________ gibi)
    final RegExp gapPattern = RegExp(r'_{2,}');

    // Metni alt tirelerden parçalara ayırıyoruz
    List<String> textParts = fullText.split(gapPattern);

    List<InlineSpan> spans = [];

    for (int i = 0; i < textParts.length; i++) {
      // 1. Normal metni ekle (Siyah)
      spans.add(TextSpan(
        text: textParts[i],
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 16,
          height: 1.8, // Satır aralığı okumayı kolaylaştırır
        ),
      ));

      // 2. Eğer sıradaki parça son parça değilse, araya bir cevap girmeli
      if (i < correctAnswers.length) {
        // Kullanıcı o soruyu boş geçmiş olabilir, kontrol edelim
        String userAns = (i < userAnswers.length) ? userAnswers[i] : "";
        String correctAns = correctAnswers[i];

        // Cevap kontrolü (büyük/küçük harf duyarsız)
        bool isCorrect = userAns.trim().toLowerCase() == correctAns.trim().toLowerCase();

        // A) Kullanıcının Cevabı
        spans.add(TextSpan(
          text: userAns.isEmpty ? " (Boş) " : " $userAns ",
          style: TextStyle(
            color: isCorrect ? Colors.green.shade700 : Colors.red.shade700,
            fontWeight: FontWeight.bold,
            fontSize: 17,
            decoration: isCorrect ? TextDecoration.underline : TextDecoration.lineThrough,
            decorationColor: isCorrect ? Colors.green : Colors.red,
            decorationThickness: 2,
          ),
        ));

        // B) Yanlışsa Doğrusunu Göster
        if (!isCorrect) {
          spans.add(TextSpan(
            text: " ($correctAns) ",
            style: TextStyle(
              color: Colors.green.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 16,
              fontStyle: FontStyle.italic,
            ),
          ));
        }
      }
    }

    return RichText(
      textAlign: TextAlign.start,
      text: TextSpan(children: spans),
    );
  }
}