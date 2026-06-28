import 'package:flutter/material.dart';
import 'package:odev/services/gemini_service.dart';

class ChatScreen extends StatefulWidget{
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>{
  final TextEditingController _controller = TextEditingController();
  final GeminiService _geminiService = GeminiService();

  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  Future<void> _sendMessage() async{
    final text = _controller.text.trim();
    if(text.isEmpty) return;
    
    setState(() {
      _messages.add({"isUser": true, "text": text});
      _isLoading = true;// yukleniyorrrrr
    });
    _controller.clear();
    
    final response = await _geminiService.sendMessage(text);
    
    setState(() {
      _messages.add({"isUser": false, "text": response ?? "Cevap alınamadı."});
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Chatbot"),
        backgroundColor: Colors.purple.shade100,
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index){
                final msg = _messages[index];
                final isUser = msg['isUser'];

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:  isUser ? Colors.purple : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12).copyWith(
                        bottomLeft: isUser ? const Radius.circular(0) : null,
                        bottomRight: !isUser ? const Radius.circular(0) : null,
                      ),
                    ),
                    child: Text(
                      msg['text'],
                      style: TextStyle(
                        color:  isUser ? Colors.white : Colors.black87 ,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(color: Colors.purple,),
            ),
          //yazma alani icin
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: "Ask something... ",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      filled: true,
                      fillColor: Colors.purple.shade50,
                    ),
                  ),
                ),
                const SizedBox(width: 8,),
                FloatingActionButton(
                  onPressed: _sendMessage,
                  backgroundColor: Colors.purple,
                  child: const Icon(Icons.send, color: Colors.white,),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}