import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_tts/flutter_tts.dart';

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key});

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final FlutterTts _flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-GB"); // İngiliz aksanı
    await _flutterTts.setPitch(1.0); // Ses tonu
    await _flutterTts.setSpeechRate(0.5); // Konuşma hızı (0.5 idealdir)
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await _flutterTts.stop(); // Önceki okumayı durdur
      await _flutterTts.speak(text);
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("My vocab notebook"), backgroundColor: Colors.purple.shade100),
        body: const Center(child: Text("Lütfen önce giriş yapın.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My vocab notebook"),
        backgroundColor: Colors.purple.shade100,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection("vocabulary")
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Hata oluştu: ${snapshot.error}"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmarks_outlined, size: 64, color: Colors.purple.shade200),
                  const SizedBox(height: 16),
                  const Text(
                    "Henüz hiç kelime eklemedin.",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              final String word = data['word'] ?? data['text'] ?? '???';
              final String meaning = data['meaning'] ?? 'Anlam yok';
              final String source = data['sourceBook'] ?? 'Bilinmiyor';

              return Dismissible(
                key: Key(docs[index].id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (direction) {
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .collection('vocabulary')
                      .doc(docs[index].id)
                      .delete();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("'$word' silindi!")),
                  );
                },
                child: Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple.shade100,
                      child: Text(
                        word.isNotEmpty ? word[0].toUpperCase() : '?',
                        style: TextStyle(color: Colors.purple.shade800, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      word,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(meaning, style: const TextStyle(fontSize: 16, color: Colors.black87)),
                        const SizedBox(height: 4),
                        Text(
                          "Kaynak: $source",
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.volume_up_rounded, color: Colors.purple),
                      onPressed: () {
                        _speak(word);
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}