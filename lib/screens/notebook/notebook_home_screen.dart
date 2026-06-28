import 'package:flutter/material.dart';
import 'vocabulary_screen.dart';
import 'note_drawing_screen.dart';
import '../../widgets/Feature_card.dart';

class NotebookHomeScreen extends StatelessWidget {
  const NotebookHomeScreen({super.key});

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
                  "Notebook\nSection",
                  style: TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 40,),

                // KART 1: Vocabulary
                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                    icon: Icons.bookmarks_rounded,
                    title: "Vocabulary",
                    subtitle: "Kaydettiğin kelimeler",
                    color: Colors.white,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const VocabularyScreen()),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // KART 2: My Notes
                SizedBox(
                  height: 110,
                  width: double.infinity,
                  child: FeatureCard(
                      icon: Icons.edit_note,
                      title: "My Notes",
                      subtitle: "Çizim yap, not al",
                      color: Colors.white,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const NoteDrawingScreen()),
                        );
                      }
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