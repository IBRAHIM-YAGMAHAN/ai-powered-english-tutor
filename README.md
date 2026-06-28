# Flutter English Learning App
A Flutter app for learning English. Has reading, listening, speaking and notebook sections. Uses Firebase for auth and data storage, Gemini AI for content generation and speech feedback, and GNews API for news articles.

Features
Reading — Level-based books and news articles. Gemini rewrites any article to your level (A1–C1). Tap any word to save it to your vocab list.
Listening — Music and podcast sections with fill-in-the-blank and comprehension quizzes.
Speaking — AI generates a word or sentence, reads it aloud, you record yourself and get feedback.
Notebook — Your saved vocabulary and freehand drawing notes.
AI Chat — Built-in assistant.


Setup
flutter pub get
Add your own google-services.json to android/app/ (Firebase)
Add your GNews and Gemini API keys
flutter run


Stack
Flutter, Firebase (Auth + Firestore), Gemini AI, GNews API, flutter_tts, record

Author
Ibrahim Ömer Yağmahan — NEU Computer Engineering
