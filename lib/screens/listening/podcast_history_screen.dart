import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PodcastHistoryScreen extends StatelessWidget {
  const PodcastHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.purple.shade50,
      appBar: AppBar(
        title: const Text("Podcast Geçmişim"),
        backgroundColor: Colors.purple.shade100,
      ),
      body: user == null
          ? const Center(child: Text("Lütfen giriş yapın."))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('listening_history')
        //  Sadece orderBy kullan, client-side filter yap
            .orderBy('lastUpdated', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          //HATA KONTROLÜ EKLENDİ
          if (snapshot.hasError) {
            debugPrint("Firestore Hatası: ${snapshot.error}");
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 10),
                  Text(
                    "Veri yüklenirken hata oluştu.\n${snapshot.error}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // Sayfayı yeniden yükle
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PodcastHistoryScreen(),
                        ),
                      );
                    },
                    child: const Text("Tekrar Dene"),
                  ),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
                  SizedBox(height: 10),
                  Text(
                    "Henüz çözülmüş bir quiz yok.",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          //  TÜM KAYITLARI AL (type alanı olmayan eski kayıtlar için)
          // Not: Eğer farklı tipte kayıtlar da varsa, type kontrolü eklenebilir
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            // type alanı yoksa VEYA 'podcast' ise göster
            return !data.containsKey('type') || data['type'] == 'podcast';
          }).toList();

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
                  SizedBox(height: 10),
                  Text(
                    "Henüz çözülmüş bir quiz yok.",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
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

              //  NULL SAFETY İYİLEŞTİRMESİ
              final attempts = data['attempts'] as List<dynamic>?;
              if (attempts == null || attempts.isEmpty) {
                return const SizedBox.shrink(); // Boş kart gösterme
              }

              final lastAttempt = attempts.last as Map<String, dynamic>;
              final score = lastAttempt['score'] ?? 0;
              final total = lastAttempt['totalQuestions'] ?? 1;

              // Tarih formatlama
              Timestamp? ts = lastAttempt['date'];
              String dateStr = ts != null
                  ? DateFormat('dd MMM yyyy, HH:mm').format(ts.toDate())
                  : "Tarih yok";

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      data['imageUrl'] ?? '',
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey.shade300,
                        width: 60,
                        height: 60,
                        child: const Icon(Icons.mic, color: Colors.white),
                      ),
                    ),
                  ),
                  title: Text(
                    data['title'] ?? 'Başlık Yok',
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
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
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
                        backgroundColor: (score / total) >= 0.5
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        child: Text(
                          "$score",
                          style: TextStyle(
                            color: (score / total) >= 0.5
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text("/$total", style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                  onTap: () {
                    // Detay sayfasına git
                    _showQuizDetails(context, data, attempts);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Quiz detaylarını gösteren bottom sheet
  void _showQuizDetails(
      BuildContext context,
      Map<String, dynamic> data,
      List<dynamic> attempts,
      ) {
    // En son denemeyi varsayılan olarak göster
    final lastAttempt = attempts.last as Map<String, dynamic>;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _QuizDetailSheet(
          title: data['title'] ?? 'Quiz Detayları',
          attempts: attempts,
          initialAttemptIndex: attempts.length - 1,
        );
      },
    );
  }
}

/// Quiz detay sayfası - StatefulWidget olarak ayrıldı
class _QuizDetailSheet extends StatefulWidget {
  final String title;
  final List<dynamic> attempts;
  final int initialAttemptIndex;

  const _QuizDetailSheet({
    required this.title,
    required this.attempts,
    required this.initialAttemptIndex,
  });

  @override
  State<_QuizDetailSheet> createState() => _QuizDetailSheetState();
}

class _QuizDetailSheetState extends State<_QuizDetailSheet> {
  late int _selectedAttemptIndex;

  @override
  void initState() {
    super.initState();
    _selectedAttemptIndex = widget.initialAttemptIndex;
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.attempts[_selectedAttemptIndex] as Map<String, dynamic>;
    final questions = attempt['questions'] as List<dynamic>? ?? [];
    final userAnswers = attempt['userAnswers'] as List<dynamic>? ?? [];
    final score = attempt['score'] ?? 0;
    final total = attempt['totalQuestions'] ?? questions.length;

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
              // ===== HEADER =====
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    // Tutma çizgisi
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    // Başlık
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),

                    // Skor göstergesi
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          (score / total) >= 0.5 ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                          color: (score / total) >= 0.5 ? Colors.amber : Colors.grey,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "$score / $total",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: (score / total) >= 0.5 ? Colors.green.shade700 : Colors.red.shade700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (score / total) >= 0.5 ? Colors.green.shade100 : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "%${((score / total) * 100).toInt()}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: (score / total) >= 0.5 ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Deneme seçici (birden fazla deneme varsa)
                    if (widget.attempts.length > 1) ...[
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(widget.attempts.length, (index) {
                            final isSelected = index == _selectedAttemptIndex;
                            final attemptData = widget.attempts[index] as Map<String, dynamic>;
                            final attemptScore = attemptData['score'] ?? 0;

                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text("${index + 1}. Deneme ($attemptScore)"),
                                selected: isSelected,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => _selectedAttemptIndex = index);
                                  }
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

              // ===== SORULAR LİSTESİ =====
              Expanded(
                child: questions.isEmpty
                    ? const Center(
                  child: Text(
                    "Sorular bulunamadı.",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
                    : ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  itemCount: questions.length,
                  itemBuilder: (context, index) {
                    final q = questions[index] as Map<String, dynamic>;
                    final questionText = q['question'] ?? 'Soru metni yok';
                    final options = q['options'] as List<dynamic>? ?? [];
                    final correctAnswer = q['answer'] as int? ?? 0;
                    final userAnswer = index < userAnswers.length
                        ? userAnswers[index] as int?
                        : null;
                    final isCorrect = userAnswer == correctAnswer;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCorrect
                              ? Colors.green.shade300
                              : Colors.red.shade300,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade200,
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Soru başlığı
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isCorrect
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(10),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: isCorrect
                                      ? Colors.green
                                      : Colors.red,
                                  child: Text(
                                    "${index + 1}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    questionText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Icon(
                                  isCorrect ? Icons.check_circle : Icons.cancel,
                                  color: isCorrect ? Colors.green : Colors.red,
                                ),
                              ],
                            ),
                          ),

                          // Şıklar
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: List.generate(options.length, (optIndex) {
                                final optionText = options[optIndex]?.toString() ?? '';
                                final isCorrectOption = optIndex == correctAnswer;
                                final isUserChoice = optIndex == userAnswer;

                                Color bgColor = Colors.transparent;
                                Color textColor = Colors.black87;
                                IconData? icon;

                                if (isCorrectOption) {
                                  bgColor = Colors.green.shade100;
                                  textColor = Colors.green.shade800;
                                  icon = Icons.check;
                                } else if (isUserChoice && !isCorrectOption) {
                                  bgColor = Colors.red.shade100;
                                  textColor = Colors.red.shade800;
                                  icon = Icons.close;
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: bgColor,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isCorrectOption
                                          ? Colors.green.shade300
                                          : (isUserChoice ? Colors.red.shade300 : Colors.grey.shade300),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        "${String.fromCharCode(65 + optIndex)})",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: textColor,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          optionText,
                                          style: TextStyle(color: textColor),
                                        ),
                                      ),
                                      if (icon != null)
                                        Icon(icon, color: textColor, size: 20),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // ===== KAPAT BUTONU =====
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
                    child: const Text(
                      "Kapat",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}