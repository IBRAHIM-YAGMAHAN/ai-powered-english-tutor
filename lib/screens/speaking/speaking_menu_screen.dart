import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../widgets/Feature_card.dart';
import '../../widgets/selectable_vocab_text.dart';
import '../../services/gemini_service.dart';

class SpeakingMenuScreen extends StatefulWidget {
  const SpeakingMenuScreen({super.key});

  @override
  State<SpeakingMenuScreen> createState() => _SpeakingMenuScreenState();
}

class _SpeakingMenuScreenState extends State<SpeakingMenuScreen> {
  final GeminiService _geminiService = GeminiService();
  final FlutterTts _flutterTts = FlutterTts(); // sese cevirmek icin
  final AudioRecorder _recorder = AudioRecorder();

  String _targetText = "";
  String _feedback = "Başlamak için yukarıdan bir mod seç.";
  String _selectedLevel = "A2";

  bool _isLoading = false;
  bool _isRecording = false;

  Future<void> _fetchAndPlay(bool isWord) async {
    setState(() {
      _isLoading = true;
      _feedback = "Seviye $_selectedLevel için içerik hazırlanıyor...";
    });

    final result = await _geminiService.generateTarget(
      isWord,
      level: _selectedLevel,
    );

    if (result != null) {
      _targetText = result.trim();
      await _flutterTts.setLanguage("en-GB"); //uk icin us icin US yaz
      await _flutterTts.speak(_targetText);

      setState(() {
        _feedback = "Şimdi dinlediğini tekrar et...";
        _isLoading = false;
      });
    } else {
      setState(() {
        _feedback = "İçerik alınamadı. İnterneti kontrol et.";
        _isLoading = false;
      });
    }
  }

  Future<void> _startRecording() async {
    final permission = await Permission.microphone.request();
    if (!permission.isGranted) return;

    final directory = await getTemporaryDirectory();
    final path =
        '${directory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    if (await _recorder.hasPermission()) {
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      setState(() => _isRecording = true);
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;

    final path = await _recorder.stop();
    setState(() => _isRecording = false);

    if (path != null && _targetText.isNotEmpty) {
      _evaluateWithGemini(path);
    }
  }

  Future<void> _evaluateWithGemini(String filePath) async {
    setState(() => _isLoading = true);

    final response = await _geminiService.evaluateSpeech(
      filePath,
      _targetText,
      level: _selectedLevel,
    );

    setState(() {
      _feedback = response ?? "Değerlendirme yapılamadı.";
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.purple.shade50,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),
                  const Text(
                    "Speaking\nSection",
                    style: TextStyle(
                      fontSize: 50,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 140, // Kart yüksekliği
                          child: FeatureCard(
                            icon: Icons.abc_rounded,
                            title: "Word",
                            subtitle: "Kelime pratiği",
                            color: Colors.deepPurple.shade100,
                            onTap: () => _fetchAndPlay(true),
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: SizedBox(
                          height: 140,
                          child: FeatureCard(
                            icon: Icons.record_voice_over_rounded,
                            title: "Sentence",
                            subtitle: "Cümle pratiği",
                            color: Colors.deepPurple.shade100,
                            onTap: () => _fetchAndPlay(false),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedLevel,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.arrow_drop_down_circle,
                          color: Colors.deepPurple,
                        ),
                        style: const TextStyle(
                          color: Colors.deepPurple,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: "A1",
                            child: Text("A1 – Beginner"),
                          ),
                          DropdownMenuItem(
                            value: "A2",
                            child: Text("A2 – Elementary"),
                          ),
                          DropdownMenuItem(
                            value: "B1",
                            child: Text("B1 – Intermediate"),
                          ),
                          DropdownMenuItem(
                            value: "B2",
                            child: Text("B2 – Upper Intermediate"),
                          ),
                          DropdownMenuItem(
                            value: "C1",
                            child: Text("C1 – Advanced"),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _selectedLevel = value);
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),
                  if (_targetText.isNotEmpty)
                    _infoCard(
                      "Söylemen Gereken:",
                      _targetText,
                      isSelectable: true,
                    ),

                  const SizedBox(height: 25),
                  Center(child: _micButton()),

                  const SizedBox(height: 10),

                  // Durum Metni
                  Center(
                    child: Text(
                      _isRecording
                          ? "Dinleniyor..."
                          : "Konuşmak için basılı tut",
                      style: TextStyle(
                        color: _isRecording ? Colors.redAccent : Colors.deepPurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ===== GERİ BİLDİRİM (FEEDBACK) =====
                  _infoCard("Geri Bildirim:", _feedback, isLoading: _isLoading),

                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _infoCard(
    String title,
    String content, {
    bool isLoading = false,
    bool isSelectable = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.purple.shade900,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : isSelectable && content.isNotEmpty
              ? SelectableVocabText(
                  content: content,
                  sourceTitle: "Speaking Practice",
                  sourceType: "speaking",
                  sourceLevel: _selectedLevel,
                )
              : Text(
                  content.isEmpty ? "..." : content,
                  style: const TextStyle(fontSize: 16, color: Colors.black87),
                ),
        ],
      ),
    );
  }

  Widget _micButton() {
    return GestureDetector(
      onLongPressStart: (_) => _startRecording(),
      onLongPressEnd: (_) => _stopRecording(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(_isRecording ? 35 : 25),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isRecording ? Colors.redAccent : Colors.deepPurple,
          boxShadow: [
            BoxShadow(
              color: _isRecording
                  ? Colors.redAccent.withOpacity(0.6)
                  : Colors.black.withOpacity(0.2),
              blurRadius: 20,
              spreadRadius: _isRecording ? 10 : 2,
            ),
          ],
        ),
        child: Icon(
          _isRecording ? Icons.mic : Icons.mic_none,
          size: 40,
          color: _isRecording ? Colors.purple.shade100 : Colors.white,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _recorder.dispose();
    _flutterTts.stop();
    super.dispose();
  }
}
