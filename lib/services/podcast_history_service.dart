import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PodcastHistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Quiz sonucunu 'listening_history' koleksiyonuna kaydeder.
  Future<void> saveQuizResult({
    required String podcastUrl,   // Benzersiz ID üretmek için
    required String podcastTitle, // Listede göstermek için
    required String podcastImage, // Görsel
    required List<Map<String, dynamic>> questions, // Sorulan sorular
    required List<int?> userAnswers, // Verilen cevaplar
    required int score, // Puan
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("Kullanıcı giriş yapmamış!");

    // Benzersiz ID: Podcast başlığının hash kodu (veya URL'den de üretilebilir)
    final docId = podcastTitle.hashCode.toString();

    // Referans hep 'listening_history' koleksiyonuna gidiyor
    final docRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('listening_history')
        .doc(docId);

    // Yeni deneme verisi
    final newAttempt = {
      'attemptNumber': 1, // Varsayılan, aşağıda güncellenir
      'date': Timestamp.now(),
      'score': score,
      'totalQuestions': questions.length,
      'questions': questions,
      'userAnswers': userAnswers,
    };

    final snapshot = await docRef.get();

    if (snapshot.exists) {
      // --- KAYIT VARSA: LİSTEYE YENİ DENEME EKLE ---
      final data = snapshot.data();
      List<dynamic> existingAttempts = data?['attempts'] ?? [];

      newAttempt['attemptNumber'] = existingAttempts.length + 1;

      await docRef.update({
        'attempts': FieldValue.arrayUnion([newAttempt]),
        'lastUpdated': Timestamp.now(), // Sıralama için tarihi güncelle
        // Başlık veya resim değiştiyse güncellemek istersen buraya ekleyebilirsin
      });

    } else {
      // --- KAYIT YOKSA: YENİ OLUŞTUR ---
      await docRef.set({
        'type': 'podcast', // <--- KRİTİK NOKTA: Tipi Podcast olarak işaretledik
        'title': podcastTitle,
        'url': podcastUrl,
        'imageUrl': podcastImage,
        'createdAt': Timestamp.now(),
        'lastUpdated': Timestamp.now(),
        'attempts': [newAttempt] // İlk deneme
      });
    }
  }
}