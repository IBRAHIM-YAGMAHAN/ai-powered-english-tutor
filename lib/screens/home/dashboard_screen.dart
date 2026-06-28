import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:odev/screens/analysis/analysis_screen.dart';
import 'package:odev/screens/chat/chat_screen.dart';
import '../../widgets/Feature_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onTabSelected,
  });

  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Text(
                      //   'Welcome back 👋',
                      //   style: theme.textTheme.titleMedium?.copyWith(
                      //     color: Colors.grey[700],
                      //   ),
                      // ),
                      // const SizedBox(height: 4),
                      Text(
                        'I.Ö.Y Academia',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      onPressed: () => FirebaseAuth.instance.signOut(),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 2. GÜNLÜK HEDEF KARTI
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bolt, size: 32, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Today\'s goal',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Finish 1 listening and 1 reading session',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 3. KATEGORİ BAŞLIĞI
              Text(
                'Practice categories',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),

              // 4. GRID MENÜ
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1, // Kartların kareye yakın durması için
                children: [
                  // Reading
                  FeatureCard(
                    title: "Reading",
                    subtitle: "Short texts",
                    icon: Icons.menu_book,
                    color: const Color(0xFFFFF3E0), // Turuncu ton
                    onTap: () => onTabSelected(1),
                  ),

                  // Listening
                  FeatureCard(
                    title: "Listening",
                    subtitle: "Audio practice",
                    icon: Icons.headphones,
                    color: const Color(0xFFE3F2FD), // Mavi ton
                    onTap: () => onTabSelected(2),
                  ),

                  // Speaking
                  FeatureCard(
                    title: "Speaking",
                    subtitle: "Pronunciation",
                    icon: Icons.mic,
                    color: const Color(0xFFE8F5E9), // Yeşil ton
                    onTap: () => onTabSelected(3),
                  ),

                  // Notebook
                  FeatureCard(
                    title: "Notebook",
                    subtitle: "Your notes",
                    icon: Icons.note_alt_outlined,
                    color: const Color(0xFFF3E5F5), // Mor ton
                    onTap: () => onTabSelected(4),
                  ),

                  // Analysis
                  FeatureCard(
                    title: "Analysis",
                    subtitle: "Your progress",
                    icon: Icons.bar_chart,
                    color: const Color(0xFFFFEBEE), // Kırmızı ton
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AnalysisScreen(),
                    )),
                  ),

                  // AI Chat
                  FeatureCard(
                    title: "AI Chat",
                    subtitle: "Assistant",
                    icon: Icons.smart_toy_rounded,
                    color: const Color(0xFFE0F7FA), // Camgöbeği ton
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => ChatScreen(),
                    )),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 5. QUICK TIPS (İpuçları)
              Text(
                'Quick tips',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '• Try to do at least 15 minutes of listening.\n'
                    '• Repeat the sentences you hear out loud.\n'
                    '• Don\'t worry about mistakes, just keep going.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[700],
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}