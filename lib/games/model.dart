import '../content/models.dart';

/// Uygulamadaki oyun türleri. Öğretmen ödevde istediklerini seçer.
enum GameType {
  pictureChoice('Resmi Bul', 'Resme bak, doğru kelimeyi seç.', '🖼️', false),
  wordToPicture('Kelimeden Resme', 'Kelimeyi oku, doğru resmi seç.', '🔎', false),
  listenChoice('Dinle ve Seç', 'Kelimeyi dinle, doğru resme dokun.', '🎧', false),
  meaningEnTr('Anlamını Bil', 'İngilizce kelimenin Türkçesini seç.', '🇹🇷', false),
  meaningTrEn('İngilizcesini Bil', 'Türkçe kelimenin İngilizcesini seç.', '🇬🇧', false),
  spelling('Harfleri Diz', 'Harfleri sırayla dizip kelimeyi yaz.', '🔤', false),
  missingLetter('Kayıp Harf', 'Eksik harfi bul.', '🧩', false),
  matching('Hafıza Kartları', 'Kartları çevir, kelimeyi resmiyle eşleştir.', '🃏', false),
  balloonPop('Balon Patlat', 'Söylenen kelimenin balonunu patlat.', '🎈', false),
  sentenceOrder('Cümle Kur', 'Kelimeleri sıraya koyup cümleyi kur.', '🧱', true),
  fillBlank('Boşluğu Doldur', 'Cümledeki boşluğa doğru kelimeyi koy.', '✏️', true),
  listenOrder('Dinle ve Diz', 'Cümleyi dinle, kelimeleri sırala.', '👂', true),
  correctSentence('Doğru Cümle', 'Doğru yazılmış cümleyi seç.', '✅', true),
  sentenceMeaning('Cümlenin Anlamı', 'Cümlenin Türkçesini seç.', '💬', true),
  prepScene('Nerede?', 'Resme bak, doğru edatı seç.', '📦', true),
  trueFalse('Doğru mu Yanlış mı?', 'Resim ve cümle uyuyor mu?', '⚖️', true);

  const GameType(this.title, this.howTo, this.emoji, this.sentence);
  final String title;
  final String howTo;
  final String emoji;
  final bool sentence;

  static GameType? byName(String n) {
    for (final g in GameType.values) {
      if (g.name == n) return g;
    }
    return null;
  }
}

/// Tek bir soru. Tür ne olursa olsun aynı modelle taşınır.
class Question {
  Question({
    required this.type,
    required this.answer,
    this.prompt = '',
    this.promptPics = const [],
    this.speak,
    this.choices = const [],
    this.choicePics = false,
    this.tokens = const [],
    this.pairs = const [],
    this.scene,
    this.word,
    this.sentence,
    this.missingIndex,
  });

  final GameType type;

  /// Doğru cevap (metin). Sıralama oyunlarında tam cümle / kelime.
  final String answer;
  final String prompt;
  final List<String> promptPics;

  /// Sesli okunacak metin.
  final String? speak;

  /// Seçenekler (doğru cevap dahil, karışık).
  final List<String> choices;

  /// Seçenekler resim (emoji) mi?
  final bool choicePics;

  /// Sıralama oyunlarında karışık parçalar.
  final List<String> tokens;

  /// Eşleştirme: (kelime, emoji) çiftleri.
  final List<(String, String)> pairs;
  final Scene? scene;
  final Word? word;
  final SentenceItem? sentence;
  final int? missingIndex;

  bool get isChoice => choices.isNotEmpty;
}

/// Bir oyun turu: aynı türden birkaç soru.
class GameRound {
  GameRound(this.type, this.questions);
  final GameType type;
  final List<Question> questions;
}

/// Ödevden oluşturulan ders: önce öğrenme kartları, sonra oyunlar, en sonda test.
class Lesson {
  Lesson({required this.cards, required this.rounds, required this.test});
  final List<LearnCard> cards;
  final List<GameRound> rounds;
  final List<Question> test;
}

class LearnCard {
  LearnCard({required this.en, this.tr, this.pics = const []});
  final String en;
  final String? tr;
  final List<String> pics;
}
