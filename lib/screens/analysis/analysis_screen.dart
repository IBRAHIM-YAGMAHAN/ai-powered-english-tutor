import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/Feature_card.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  bool _isLoading = true;

  int _podcastCount = 0;
  int _musicCount = 0;
  int _totalScore = 0;
  int _totalQuestions = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('listening_history')
          .get();

      int podcastCount = 0;
      int musicCount = 0;
      int totalScore = 0;
      int totalQuestions = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final type = data['type'] ?? 'podcast';
        final attempts = (data['attempts'] as List<dynamic>?) ?? [];

        if (type == 'podcast') {
          podcastCount += attempts.length;
        } else if (type == 'music') {
          musicCount += attempts.length;
        }

        for (var attempt in attempts) {
          totalScore += (attempt['score'] as int?) ?? 0;
          totalQuestions += (attempt['totalQuestions'] as int?) ?? 0;
        }
      }

      setState(() {
        _podcastCount = podcastCount;
        _musicCount = musicCount;
        _totalScore = totalScore;
        _totalQuestions = totalQuestions;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Hata: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Analiz"),
        backgroundColor: Colors.purple.shade100,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadData();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.purple))
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    final total = _podcastCount + _musicCount;

    if (total == 0) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              "Henüz veri yok",
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              "Podcast veya müzik quizi çözdüğünde\nburada istatistiklerini göreceksin",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // İSTATİSTİK KARTLARI (GridView + FeatureCard)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.3, // Kartları biraz yatay yapar
            children: [
              FeatureCard(
                icon: Icons.podcasts,
                title: _podcastCount.toString(),
                subtitle: "Podcast",
                color: Colors.orange.shade100,
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.music_note,
                title: _musicCount.toString(),
                subtitle: "Müzik",
                color: Colors.blue.shade100,
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.check_circle,
                title: _totalScore.toString(),
                subtitle: "Toplam Doğru",
                color: Colors.green.shade100,
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.percent,
                title: _totalQuestions > 0
                    ? "${((_totalScore / _totalQuestions) * 100).toStringAsFixed(0)}%"
                    : "0%",
                subtitle: "Başarı Oranı",
                color: Colors.purple.shade100,
                onTap: () {},
              ),
            ],
          ),

          const SizedBox(height: 24),
          // PIE CHART KARTI
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.shade50, // Mor gölge
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  "Aktivite Dağılımı",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 250,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 50,
                      sections: _buildPieSections(total),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Legend
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegend(Colors.orange, "Podcast"),
                    const SizedBox(width: 24),
                    _buildLegend(Colors.blue, "Müzik"),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  List<PieChartSectionData> _buildPieSections(int total) {
    if (total == 0) return [];

    final podcastPercent = (_podcastCount / total * 100).round();
    final musicPercent = (_musicCount / total * 100).round();

    return [
      if (_podcastCount > 0)
        PieChartSectionData(
          color: Colors.orange.shade400,
          value: _podcastCount.toDouble(),
          title: '$podcastPercent%',
          radius: 80,
          titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      if (_musicCount > 0)
        PieChartSectionData(
          color: Colors.blue.shade400,
          value: _musicCount.toDouble(),
          title: '$musicPercent%',
          radius: 80,
          titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
    ];
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }
}