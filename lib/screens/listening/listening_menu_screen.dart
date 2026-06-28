import 'package:flutter/material.dart';
import 'listening_discovery_screen.dart';
import '../../widgets/Feature_card.dart';

class ListeningMenuScreen extends StatelessWidget {
  const ListeningMenuScreen({super.key});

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
                // Başlık
                const Text(
                  "Listening \nSection",
                  style: TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                // Music Kartı
                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                    icon: Icons.headset, // Alternatif: Icons.music_note
                    title: "Music",
                    subtitle: "Müzik ile İngilizce öğren",
                    color: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                          const ListeningDiscoveryScreen(isMusic: true),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Podcast Kartı
                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                    icon: Icons.podcasts,
                    title: "Podcast",
                    subtitle: "Güncel podcast serileri",
                    color: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                          const ListeningDiscoveryScreen(isMusic: false),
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