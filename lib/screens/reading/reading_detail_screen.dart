import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/reading_material_model.dart';
import '../../widgets/selectable_vocab_text.dart';

class ReadingDetailScreen extends StatefulWidget {
  final ReadingMaterial material;

  const ReadingDetailScreen({super.key, required this.material});

  @override
  State<ReadingDetailScreen> createState() => _ReadingDetailScreenState();
}

class _ReadingDetailScreenState extends State<ReadingDetailScreen> {
  bool _isLoading = true;
  String _errorMessage = '';
  List<String> _pages = [];
  int _currentPageIndex = 0;

  // PageController ekledik: Sayfayı kodla değiştirmek (zıplamak) için gerekli
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    // Başlangıçta 0. sayfa
    _pageController = PageController(initialPage: 0);
    _loadAndProcessContent();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // --- İÇERİK YÜKLEME VE PARÇALAMA ---
  Future<void> _loadAndProcessContent() async {
    String fullText = "";

    try {
      final m = widget.material;

      // 1) Haber ise
      if (m.type == 'news') {
        final userLevel = await _getUserLevel();
        final levels = m.levels ?? {};
        fullText = (levels[userLevel] ?? levels['B1'] ?? levels['A1'])?.toString() ?? "İçerik bulunamadı.";
      }
      // 2) Kitap ise
      else {
        final url = m.contentUrl;
        if (url != null && url.trim().isNotEmpty) {
          final res = await http.get(Uri.parse(url));
          if (res.statusCode == 200) {
            fullText = utf8.decode(res.bodyBytes);
          } else {
            _errorMessage = "Hata: ${res.statusCode}";
          }
        } else {
          _errorMessage = "İçerik URL'si bulunamadı.";
        }
      }

      if (_errorMessage.isEmpty && fullText.isNotEmpty) {
        // Metni sayfalara böl
        _pages = _splitTextIntoPages(fullText, 900);

        // --- ÖNEMLİ: Sayfalar oluştuktan sonra kayıtlı sayfayı bul ---
        await _loadSavedPage();
      } else if (_errorMessage.isEmpty) {
        _errorMessage = "İçerik boş geldi.";
      }

    } catch (e) {
      _errorMessage = "Bağlantı hatası: $e";
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --- KALINAN YERİ YÜKLEME ---
  Future<void> _loadSavedPage() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final snapshot = await docRef.get();

      if (snapshot.exists) {
        final data = snapshot.data();
        // 'reading_progress' map'inden bu kitabın ID'sine karşılık gelen sayfayı al
        if (data != null && data.containsKey('reading_progress')) {
          final progressMap = data['reading_progress'] as Map<String, dynamic>;
          // Kitabın ID'sini (widget.material.id) kullanarak değeri çek
          final savedPage = progressMap[widget.material.id];

          if (savedPage != null && savedPage is int) {
            // Eğer kayıtlı sayfa, toplam sayfa sayısından büyükse son sayfayı al
            int targetPage = savedPage;
            if (targetPage >= _pages.length) targetPage = _pages.length - 1;
            if (targetPage < 0) targetPage = 0;

            _currentPageIndex = targetPage;

            // Controller hazır olduğunda o sayfaya zıpla
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_pageController.hasClients) {
                _pageController.jumpToPage(targetPage);
              }
            });
          }
        }
      }
    } catch (e) {
      print("Kayıtlı sayfa yüklenirken hata: $e");
    }
  }

  // --- İLERLEMEYİ KAYDETME ---
  Future<void> _saveProgress(int pageIndex) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

      // Firestore'da map içinde güncelleme yapmak için "nokta notasyonu" kullanılır.
      // reading_progress.kitapId = sayfaNo
      await docRef.update({
        "reading_progress.${widget.material.id}": pageIndex
      });
    } catch (e) {
      // Eğer doküman yoksa veya 'reading_progress' alanı hiç yoksa hata verebilir.
      // Bu durumda set ile merge ederek oluştururuz.
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          "reading_progress": {
            widget.material.id: pageIndex
          }
        }, SetOptions(merge: true));
      }
    }
  }

  List<String> _splitTextIntoPages(String text, int targetLength) {
    List<String> pages = [];
    int start = 0;
    while (start < text.length) {
      int end = start + targetLength;
      if (end >= text.length) {
        end = text.length;
      } else {
        int lastSpace = text.lastIndexOf(' ', end);
        if (lastSpace != -1 && lastSpace > start) {
          end = lastSpace;
        }
      }
      pages.add(text.substring(start, end).trim());
      start = end;
    }
    return pages;
  }

  Future<String> _getUserLevel() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'A1';
    final snap = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    return snap.data()?['level']?.toString() ?? 'A1';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.material.title),
        backgroundColor: Colors.purple.shade100,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(child: Text(_errorMessage))
          : Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController, // Controller'ı buraya bağladık
              itemCount: _pages.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPageIndex = index;
                });
                // Her sayfa değişiminde Firestore'a kaydet
                _saveProgress(index);
              },
              itemBuilder: (context, index) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SelectableVocabText(
                    content: _pages[index],
                    sourceTitle: widget.material.title,
                    sourceType: widget.material.type,
                    sourceLevel: widget.material.level,
                  ),
                );
              },
            ),
          ),
          Container(
            color: Colors.purple.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Sayfa: ${_currentPageIndex + 1}"),
                Text("%${((_currentPageIndex + 1) / _pages.length * 100).toStringAsFixed(0)}"),
              ],
            ),
          ),
        ],
      ),
    );
  }
}