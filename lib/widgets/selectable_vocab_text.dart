import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/gemini_service.dart';

class SelectableVocabText extends StatefulWidget {
  final String content;
  final String sourceTitle;
  final String sourceType;
  final String? sourceLevel;

  const SelectableVocabText({
    super.key,
    required this.content,
    required this.sourceTitle,
    required this.sourceType,
    this.sourceLevel,
  });

  @override
  State<SelectableVocabText> createState() => _SelectableVocabTextState();
}

class _SelectableVocabTextState extends State<SelectableVocabText> {
  final TextEditingController _meaningControl = TextEditingController();
  final GeminiService _geminiService = GeminiService();

  @override
  void dispose() {
    _meaningControl.dispose();
    super.dispose();
  }

  Future<void> _saveToVocabulary(String selectedText, String meaning) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Kaydetmek için giriş yapmalısın.")),
        );
      }
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('vocabulary')
          .add({
        'text': selectedText,
        'word': selectedText,
        'meaning': meaning,
        'source': widget.sourceType,
        'sourceBook': widget.sourceTitle,
        'level': widget.sourceLevel,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("'$selectedText' kaydedildi ✅"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
      }
    }
  }

  void _openSheet(String selectedText) {
    _meaningControl.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return _VocabBottomSheet(
          selectedText: selectedText,
          meaningController: _meaningControl,
          geminiService: _geminiService,
          onSave: (meaning) => _saveToVocabulary(selectedText, meaning),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SelectableText(
      widget.content,
      style: const TextStyle(fontSize: 18, height: 1.6),
      contextMenuBuilder: (context, editableTextState) {
        final selected = editableTextState.textEditingValue.selection
            .textInside(editableTextState.textEditingValue.text)
            .trim();

        if (selected.isEmpty) {
          return AdaptiveTextSelectionToolbar.editableText(editableTextState: editableTextState);
        }

        return AdaptiveTextSelectionToolbar(
          anchors: editableTextState.contextMenuAnchors,
          children: [
            Container(
              color: Colors.white,
              child: TextButton.icon(
                onPressed: () {
                  editableTextState.hideToolbar();
                  _openSheet(selected);
                },
                icon: const Icon(Icons.translate_sharp, size: 20, color: Colors.deepPurple),
                label: const Text("Sözlüğe Ekle", style: TextStyle(color: Colors.deepPurple)),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Ayrı StatefulWidget - Gemini anlamı için
class _VocabBottomSheet extends StatefulWidget {
  final String selectedText;
  final TextEditingController meaningController;
  final GeminiService geminiService;
  final Function(String) onSave;

  const _VocabBottomSheet({
    required this.selectedText,
    required this.meaningController,
    required this.geminiService,
    required this.onSave,
  });

  @override
  State<_VocabBottomSheet> createState() => _VocabBottomSheetState();
}

class _VocabBottomSheetState extends State<_VocabBottomSheet> {
  String? _aiMeaning;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMeaning();
  }

  Future<void> _fetchMeaning() async {
    try {
      final meaning = await widget.geminiService.getWordMeaning(widget.selectedText);
      if (mounted) {
        setState(() {
          _aiMeaning = meaning;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiMeaning = "Anlam bulunamadı";
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Seçilen kelime
          Text(
            widget.selectedText,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.purple,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Gemini'den gelen anlam
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.purple.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.purple.shade100),
            ),
            child: _isLoading
                ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purple),
                ),
                SizedBox(width: 10),
                Text("Anlam aranıyor...", style: TextStyle(color: Colors.purple)),
              ],
            )
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 16, color: Colors.purple.shade400),
                    const SizedBox(width: 6),
                    Text(
                      "Meaning:",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.purple.shade400,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _aiMeaning ?? "Anlam bulunamadı",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.purple.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Kullanıcının kendi anlamını yazacağı alan
          TextField(
            controller: widget.meaningController,
            autofocus: false,
            decoration: InputDecoration(
              hintText: "Kendi anlamını yaz...",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.purple, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Kaydet butonu
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final meaning = widget.meaningController.text.trim();
                if (meaning.isEmpty) return;
                widget.onSave(meaning);
              },
              icon: const Icon(Icons.bookmark_add),
              label: const Text("Kaydet"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}