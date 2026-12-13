/// İçerik deposunun veri modelleri.
library;

bool startsWithVowelSound(String w) {
  final s = w.toLowerCase();
  if (s.isEmpty) return false;
  const vowels = 'aeiou';
  // Özel durumlar
  for (final p in ['uni', 'use', 'eu', 'one', 'u.']) {
    if (s.startsWith(p)) return false;
  }
  for (final p in ['hour', 'honest', 'honour']) {
    if (s.startsWith(p)) return true;
  }
  return vowels.contains(s[0]);
}

class Word {
  Word({
    required this.id,
    required this.en,
    required this.tr,
    required this.emoji,
    required this.pluralRaw,
    required this.flags,
    required this.groupId,
    required this.level,
  });

  final String id; // ham ingilizce (~ ile ayrıştırılmış olabilir)
  final String en; // gösterilen ingilizce
  final String tr;
  final String emoji;
  final String pluralRaw;
  final Set<String> flags;
  final String groupId;
  final int level;

  bool get uncountable => flags.contains('u');
  bool get pluralOnly => flags.contains('pl');
  bool get proper => flags.contains('p');
  bool get hasEmoji => emoji.isNotEmpty;

  String get article {
    if (flags.contains('an')) return 'an';
    if (flags.contains('a')) return 'a';
    return startsWithVowelSound(en) ? 'an' : 'a';
  }

  /// "a cat", "an apple", "milk", "jeans"
  String get withArticle {
    if (uncountable || pluralOnly || proper) return en;
    return '$article $en';
  }

  String get plural {
    if (pluralRaw.isNotEmpty) return pluralRaw;
    if (uncountable || pluralOnly) return en;
    return pluralize(en);
  }

  bool get countable => !uncountable && !pluralOnly && !proper;
}

String pluralize(String w) {
  final parts = w.split(' ');
  final last = parts.last;
  String p;
  final l = last.toLowerCase();
  const irregular = {
    'man': 'men',
    'woman': 'women',
    'child': 'children',
    'person': 'people',
    'foot': 'feet',
    'tooth': 'teeth',
    'mouse': 'mice',
    'goose': 'geese',
    'sheep': 'sheep',
    'fish': 'fish',
    'deer': 'deer',
    'knife': 'knives',
    'leaf': 'leaves',
    'wolf': 'wolves',
    'shelf': 'shelves',
    'scarf': 'scarves',
    'loaf': 'loaves',
    'half': 'halves',
    'life': 'lives',
    'wife': 'wives',
    'thief': 'thieves',
    'potato': 'potatoes',
    'tomato': 'tomatoes',
    'hero': 'heroes',
    'mango': 'mangoes',
    'volcano': 'volcanoes',
  };
  if (irregular.containsKey(l)) {
    p = irregular[l]!;
  } else if (RegExp(r'(s|sh|ch|x|z)$').hasMatch(l)) {
    p = '${last}es';
  } else if (RegExp(r'[^aeiou]y$').hasMatch(l)) {
    p = '${last.substring(0, last.length - 1)}ies';
  } else {
    p = '${last}s';
  }
  parts[parts.length - 1] = p;
  return parts.join(' ');
}

class WordGroup {
  WordGroup(this.id, this.tr, this.emoji, this.level);
  final String id;
  final String tr;
  final String emoji;
  final int level;
  final List<Word> words = [];
}

class Verb {
  Verb({
    required this.base,
    required this.s3,
    required this.ing,
    required this.past,
    required this.tr,
    required this.emoji,
    required this.tags,
    required this.objects,
  });
  final String base, s3, ing, past, tr, emoji;
  final Set<String> tags;
  final List<String> objects;
  String get id => 'v:$base';
  int get level => tags.contains('3') ? 3 : tags.contains('2') ? 2 : 1;
}

class PlacePrep {
  PlacePrep(this.en, this.tr, this.emoji, this.level);
  final String en, tr, emoji;
  final int level;
}

class SceneObject {
  SceneObject(this.en, this.tr, this.gen, this.emoji);
  final String en, tr, gen, emoji;
}

class SceneThing {
  SceneThing(this.en, this.tr, this.emoji);
  final String en, tr, emoji;
}

class TimePrep {
  TimePrep(this.prep, this.phrase, this.tr, this.level);
  final String prep, phrase, tr;
  final int level;
}

class MovePrep {
  MovePrep(this.en, this.tr, this.emoji, this.sentence, this.sentenceTr);
  final String en, tr, emoji, sentence, sentenceTr;
}

class Phrase {
  Phrase(this.en, this.tr, this.emoji, this.groupId);
  final String en, tr, emoji, groupId;
}

class PhraseGroup {
  PhraseGroup(this.id, this.tr, this.emoji, this.level);
  final String id, tr, emoji;
  final int level;
  final List<Phrase> phrases = [];
}

/// Bir cümle sorusunun hammaddesi.
class SentenceItem {
  SentenceItem({
    required this.en,
    this.tr,
    this.pics = const [],
    this.blank,
    this.options = const [],
    this.source = '',
    this.scene,
    this.hint,
  });

  /// Tam ingilizce cümle.
  final String en;
  final String? tr;

  /// Resimde gösterilecek emojiler.
  final List<String> pics;

  /// Boşluk bırakılacak ifade (cümlede birebir geçer). null ise boşluk oyunu yok.
  final String? blank;

  /// Boşluk için yanlış seçenekler (doğru cevap dahil değil).
  final List<String> options;

  /// Hangi yapıdan geldiği.
  final String source;

  /// Edat sahnesi (yer edatları için).
  final Scene? scene;

  /// Küçük ipucu metni (ör. "yakın", "uzak").
  final String? hint;

  bool get hasBlank => blank != null && en.contains(blank!) && options.isNotEmpty;

  /// Kelimelere ayrılmış hali (sıralama oyunu için).
  List<String> get tokens => en.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
}

class Scene {
  Scene({required this.thing, required this.object, required this.prep, this.object2});
  final String thing; // emoji
  final String object; // emoji
  final String? object2; // between için
  final String prep;
}
