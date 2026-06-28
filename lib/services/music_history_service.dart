import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MusicHistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Müzik quiz sonucunu kaydeder
  Future<void> saveQuizResult({
    required String songTitle,
    required String songUrl,
    required String lyrics,
    required List<String> answers,
    required List<String> userAnswers,
    required int score,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("Kullanıcı giriş yapmamış!");

    final docId = songTitle.hashCode.toString();

    final docRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('listening_history')
        .doc(docId);

    final newAttempt = {
      'attemptNumber': 1,
      'date': Timestamp.now(),
      'score': score,
      'totalQuestions': answers.length,
      'lyrics': lyrics,
      'answers': answers,
      'userAnswers': userAnswers,
    };

    final snapshot = await docRef.get();

    if (snapshot.exists) {
      final data = snapshot.data();
      List<dynamic> existingAttempts = data?['attempts'] ?? [];
      newAttempt['attemptNumber'] = existingAttempts.length + 1;

      await docRef.update({
        'attempts': FieldValue.arrayUnion([newAttempt]),
        'lastUpdated': Timestamp.now(),
      });
    } else {
      await docRef.set({
        'type': 'music',
        'title': songTitle,
        'url': songUrl,
        'createdAt': Timestamp.now(),
        'lastUpdated': Timestamp.now(),
        'attempts': [newAttempt],
      });
    }
  }

  /// Müzik geçmişi stream'i
  Stream<QuerySnapshot> getMusicHistory() {
    final user = _auth.currentUser;
    if (user == null) throw Exception("Kullanıcı giriş yapmamış!");

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('listening_history')
        .orderBy('lastUpdated', descending: true)
        .snapshots();
  }
}