import 'package:flutter/material.dart';

import 'reading_screen.dart';
import 'news_list_screen.dart';
import '../../widgets/Feature_card.dart';

class ReadingMenuScreen extends StatelessWidget {
  const ReadingMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.purple.shade50,
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Reading \n Section",
                  style: TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                    icon: Icons.menu_book,
                    title: "Level Based Books",
                    subtitle: "Seviyene uygun kitaplar",
                    color: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReadingScreen(mode: 'level'),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                    icon: Icons.newspaper,
                    title: "Level Based News",
                    subtitle: "Haber okuyarak öğren",
                    color: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NewsListScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                    icon: Icons.library_books,
                    title: "General Books",
                    subtitle: "Genel kütüphane",
                    color: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReadingScreen(mode: 'general'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
