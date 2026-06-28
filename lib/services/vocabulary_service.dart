import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VocabularyService {
  const VocabularyService();

  Future<void> save({
    required String text,
    required String meaning,
    required String source, // 'news' | 'reading' | 'listening'
    String? sourceTitle,
    String? sourceUrl,
    String? level,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("Önce giriş yapmalısın.");
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('vocabulary')
        .add({
      'text': text,
      'word': text, // şimdilik aynı bırak
      'meaning': meaning,
      'source': source,
      'sourceTitle': sourceTitle,
      'sourceUrl': sourceUrl,
      'level': level,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
