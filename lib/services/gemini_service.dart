import 'package:flutter/cupertino.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:io';

class GeminiService {
  static const String _apiKey = "AIzaSyBD_Z5ZSb5slrzHTEsfXiRon_2djIsSfhE";

  late final GenerativeModel _model;

  GeminiService() {
    //gemini 1.5 flash bedava o yuzden fndnfisjk ama olmadi 2.5ga gectik
    _model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
  }

  // msj gonder al
  Future<String?> sendMessage(String message) async {
    try {
      final content = [Content.text(message)];
      final response = await _model.generateContent(content);
      return response.text;
    } catch (e) {
      print("An error have been occurred about AI: $e");
      return "Connection error: Please check your internet connection or API key.";
    }
  }

  //sarkiyi al bosluklu ver
  Future<String?> createGapFillLyrics(String lyrics) async {
    final prompt =
    '''
      Sen bir İngilizce öğretmenisin. Görevin öğrencilere "Listening" egzersizi hazırlamak.
      
      Aşağıdaki şarkı sözlerini al ve içinden SADECE 5 kelimeyi boşluk yap.
      
      Kurallar:
      1. TÜM METNİ AYNEN KORU, sadece 5 kelimeyi "_____" ile değiştir.
      2. Boşluklar metnin farklı yerlerinde olsun (başta, ortada, sonda).
      3. Art arda satırlarda boşluk olmasın, dağıt.
      4. Fiil, sıfat veya isim seç (the, a, is, are gibi basit kelimeler olmasın).
      5. Hiçbir açıklama yazma, sadece metni ver.
      6. En sona "Answers: kelime1, kelime2, kelime3, kelime4, kelime5" ekle.
      
      Şarkı Sözleri:
      $lyrics
    ''';
    return await sendMessage(prompt);
  }

  Future<String?> rewriteNewsToLevel({
    required String level, // "A1", "A2", "B1", "B2", "C1"
    required String originalText,
  }) async {
    final prompt =
    '''
      You are an English teacher.
      Rewrite the news text to CEFR level $level.
      
      Rules:
      - Keep the main meaning and facts.
      - Level 1: very short sentences, very common words.
      - Level 2: medium sentences, explain 1-2 hard words briefly.
      - Level 3: close to original, just slightly clearer.
      - Output ONLY the rewritten text. No titles, no bullet lists, no extra comments.
      
      NEWS TEXT:
      $originalText
      ''';
    return await sendMessage(prompt);
  }

  // 1. Rastgele Kelime veya Cümle Üretme
  Future<String?> generateTarget(bool isWord, {String level = "A2"}) async {
    final prompt = isWord
        ? "Give me ONE English word at $level level. No explanation."
        : "Give me ONE English sentence at $level level. No explanation.";
    return await sendMessage(prompt);
  }

  // 2. Ses Dosyasını Analiz Etme
  Future<String?> evaluateSpeech(
      String audioPath,
      String targetText, {
        String level = "A2",
      }) async {
    try {
      final audioBytes = await File(audioPath).readAsBytes();

      final prompt =
      """
        Evaluate pronunciation for a $level English learner.
        Target sentence: "$targetText"
        
        Listen to the attached audio and provide:
        1. What the student said (short transcription)
        2. Pronunciation score out of 10
        3. Brief and kind feedback in Turkish if there are mistakes
        
        Keep the response short and clear.
        """;

      final response = await _model.generateContent([
        Content.multi([TextPart(prompt), DataPart('audio/m4a', audioBytes)]),
      ]);

      return response.text;
    } catch (e) {
      return "Analiz hatası: $e";
    }
  }

  Future<String?> generatePodcastQuestions(String topic) async {
    final prompt = '''
     Aşağıdaki konu hakkında bir podcast metni varmış gibi düşün: "$topic".
      Bu konuyla ilgili İngilizce 5 adet çoktan seçmeli anlama sorusu hazırla.
      Sorular ve şıklar İngilizce olsun. 
      
      Cevabı SADECE ve SADECE saf JSON formatında döndür. 
      Markdown formatı (```json ... ```) ASLA kullanma. Direkt parantez ile başla.
      
      Format şu şekilde olmalı:
      [
        {"question": "Soru metni", "options": ["A", "B", "C", "D"], "answer": 0},
        {"question": "Soru metni", "options": ["A", "B", "C", "D"], "answer": 2}
      ]
      Not: "answer" doğru şıkkın index numarası olsun (0-3 arası).
    ''';
    return await sendMessage(prompt);
  }

  // 2. Chatbot Önerisi (Görseldeki "Describe what you want" için)
  Future<String?> recommendContent(String description) async {
    final prompt = "Kullanıcı şu tarz bir içerik dinlemek istiyor: '$description'. Buna en uygun İngilizce şarkı veya podcast ismini sadece 'Sanatçı - İsim' olarak döndür.";
    return await sendMessage(prompt);
  }

  // Kelime anlamını getir (Vocabulary için)
  Future<String?> getWordMeaning(String word) async {
    final prompt = '''
      "$word" kelimesinin Türkçe anlamını ver.
      Sadece kısa ve öz anlamı yaz, başka hiçbir şey ekleme.
      Birden fazla anlamı varsa virgülle ayır.
      Örnek: "run" -> "koşmak, çalıştırmak"
    ''';
    return await sendMessage(prompt);
  }

  // Şarkı sözlerini al ve boşluklu hale getir (Music Player için)
  Future<String?> getMusicLyricsWithGaps(String songTitle) async {
    try {
      // 1. Şarkı sözlerini al
      final lyricsPrompt = '''
        ""$songTitle" adlı şarkının **tam ve doğru İngilizce şarkı sözlerini** yaz.
      **BUTUN sarkiyi yaz**, **orijinal dizeleri sırasıyla** yaz.
      **Sadece şarkı sözlerini** yaz; başlık, açıklama, yorum, çeviri veya ek metin **KESİNLİKLE ekleme**.
      ''';

      final lyrics = await sendMessage(lyricsPrompt);

      if (lyrics == null || lyrics.isEmpty) return null;

      // 2. Boşluklu hale getir
      return await createGapFillLyrics(lyrics);
    } catch (e) {
      print("Lyrics hatası: $e");
      return null;
    }
  }

}