import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/reading_material_model.dart'; // Model bir üstün üstünde
import 'reading_detail_screen.dart';

class ReadingScreen extends StatelessWidget {
  final String mode; // 'level' veya 'general'
  const ReadingScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(mode == 'level' ? "Seviyeli Kitaplar" : "Genel Kitaplar"),
        backgroundColor: Colors.purple.shade100,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getQuery(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Kitap bulunamadı."));

          final docs = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final book = ReadingMaterial.fromFirestore(data, docs[index].id);

              return Card(
                child: ListTile(
                  leading: const Icon(Icons.book, color: Colors.purple),
                  title: Text(book.title),
                  subtitle: Text(book.level ?? "Genel"),
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingDetailScreen(material: book)));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Stream<QuerySnapshot> _getQuery() {
    final ref = FirebaseFirestore.instance.collection('reading_materials');
    if (mode == 'level') {
      return ref.where('type', isEqualTo: 'book').where('level', isNull: false).snapshots();
    } else {
      return ref.where('type', isEqualTo: 'book').snapshots();
    }
  }
}