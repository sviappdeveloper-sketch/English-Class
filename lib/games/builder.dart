import 'dart:math';

import '../content/bank.dart';
import '../content/models.dart';
import '../content/structures.dart';
import '../data/models.dart';
import 'model.dart';

/// Öğretmenin ödevinden oyunları ve testi otomatik üretir. Yapay zeka gerekmez.
class LessonBuilder {
  LessonBuilder(this.bank, this.hw, {int? seed}) : rnd = Random(seed);
  final ContentBank bank;
  final Homework hw;
  final Random rnd;

  late final List<Word> words = _collectWords();
  late final List<SentenceItem> sentences = _collectSentences();

  static final _letters = RegExp(r'^[a-zA-Z]+$');

  List<Word> _collectWords() {
    final out = <Word>[];
    for (final id in hw.words) {
      final w = bank.words[id];
      if (w != null) out.add(w);
    }
    for (final c in hw.custom) {
      if (c.isSentence || c.en.trim().isEmpty) continue;
      out.add(Word(
        id: 'c:${c.en}',
        en: c.en.trim(),
        tr: c.tr.trim(),
        emoji: c.emoji.trim(),
        pluralRaw: '',
        flags: {},
        groupId: 'custom',
        level: 1,
      ));
    }
    return out;
  }

  List<SentenceItem> _collectSentences() {
    final g = Gen(bank, rnd, selected: words);
    final out = <SentenceItem>[];
    for (final id in hw.structures) {
      final s = structures.where((e) => e.id == id).firstOrNull;
      if (s == null) continue;
      final items = s.gen(g)..shuffle(rnd);
      out.addAll(_dedupe(items).take(10));
    }
    final place = [for (final p in hw.preps) if (p.startsWith('place:')) p.substring(6)];
    final time = [for (final p in hw.preps) if (p.startsWith('time:')) p.substring(5)];
    final move = [for (final p in hw.preps) if (p.startsWith('move:')) p.substring(5)];
    if (place.isNotEmpty) out.addAll(_dedupe(placeSentences(g, prepFilter: place)).take(12));
    if (time.isNotEmpty) {
      final st = structures.firstWhere((e) => e.id == 'prep_time');
      out.addAll(_dedupe(st.gen(g).where((s) => time.contains(s.blank)).toList()).take(10));
    }
    if (move.isNotEmpty) {
      final st = structures.firstWhere((e) => e.id == 'prep_move');
      out.addAll(st.gen(g).where((s) => move.contains(s.blank)));
    }
    for (final gid in hw.phrases) {
      final pg = bank.phraseGroups.where((e) => e.id == gid).firstOrNull;
      if (pg == null) continue;
      for (final p in pg.phrases) {
        out.add(SentenceItem(en: p.en, tr: p.tr.isEmpty ? null : p.tr, pics: p.emoji.isEmpty ? [pg.emoji] : [p.emoji], source: 'phrase'));
      }
    }
    for (final c in hw.custom) {
      if (!c.isSentence) continue;
      out.add(SentenceItem(en: c.en.trim(), tr: c.tr.trim().isEmpty ? null : c.tr.trim(), pics: c.emoji.isEmpty ? [] : [c.emoji], source: 'custom'));
    }
    return out;
  }

  List<SentenceItem> _dedupe(List<SentenceItem> l) {
    final seen = <String>{};
    return [for (final s in l) if (seen.add(s.en)) s];
  }

  // ---------- yardımcılar ----------
  List<T> _shuffled<T>(Iterable<T> l) => l.toList()..shuffle(rnd);

  List<T> _take<T>(List<T> pool, int n) {
    if (pool.isEmpty) return [];
    final out = <T>[];
    var bag = _shuffled(pool);
    while (out.length < n) {
      if (bag.isEmpty) bag = _shuffled(pool);
      out.add(bag.removeLast());
    }
    return out;
  }

  List<Word> get picWords => words.where((w) => w.hasEmoji).toList();

  /// Yanlış seçenekler için kelime havuzu (ödevdeki kelimeler + aynı temadan).
  List<Word> _distractorWords(Word w, {bool needEmoji = false, bool needTr = false}) {
    bool ok(Word x) =>
        x.en.toLowerCase() != w.en.toLowerCase() &&
        (!needEmoji || (x.hasEmoji && x.emoji != w.emoji)) &&
        (!needTr || (x.tr.isNotEmpty && x.tr != w.tr));
    final l = words.where(ok).toList();
    if (l.length < 3) {
      final grp = bank.group(w.groupId)?.words ?? const <Word>[];
      l.addAll(grp.where(ok).where((x) => !l.contains(x)));
    }
    if (l.length < 3) {
      l.addAll(_shuffled(bank.words.values.where(ok)).take(6));
    }
    return _shuffled(l);
  }

  List<String> _choicesWith(String answer, Iterable<String> others, [int n = 4]) {
    final set = <String>{answer};
    for (final o in others) {
      if (set.length >= n) break;
      if (o.trim().isEmpty) continue;
      set.add(o);
    }
    return _shuffled(set);
  }

  // ---------- kelime oyunları ----------
  Question qPictureChoice(Word w) => Question(
        type: GameType.pictureChoice,
        answer: w.en,
        promptPics: [w.emoji],
        prompt: 'What is this?',
        choices: _choicesWith(w.en, _distractorWords(w).map((e) => e.en)),
        word: w,
      );

  Question qWordToPicture(Word w) => Question(
        type: GameType.wordToPicture,
        answer: w.emoji,
        prompt: w.en,
        speak: w.en,
        choices: _choicesWith(w.emoji, _distractorWords(w, needEmoji: true).map((e) => e.emoji)),
        choicePics: true,
        word: w,
      );

  Question qListenChoice(Word w) => Question(
        type: GameType.listenChoice,
        answer: w.emoji,
        speak: w.en,
        choices: _choicesWith(w.emoji, _distractorWords(w, needEmoji: true).map((e) => e.emoji)),
        choicePics: true,
        word: w,
      );

  Question qBalloon(Word w) => Question(
        type: GameType.balloonPop,
        answer: w.en,
        speak: w.en,
        choices: _choicesWith(w.en, _distractorWords(w).map((e) => e.en), 5),
        word: w,
      );

  Question qMeaningEnTr(Word w) => Question(
        type: GameType.meaningEnTr,
        answer: w.tr,
        prompt: w.en,
        speak: w.en,
        promptPics: w.hasEmoji ? [w.emoji] : const [],
        choices: _choicesWith(w.tr, _distractorWords(w, needTr: true).map((e) => e.tr)),
        word: w,
      );

  Question qMeaningTrEn(Word w) => Question(
        type: GameType.meaningTrEn,
        answer: w.en,
        prompt: w.tr,
        choices: _choicesWith(w.en, _distractorWords(w).map((e) => e.en)),
        word: w,
      );

  Question qSpelling(Word w) {
    final letters = w.en.toLowerCase().split('');
    var mixed = _shuffled(letters);
    for (var i = 0; i < 5 && mixed.join() == letters.join(); i++) {
      mixed = _shuffled(letters);
    }
    return Question(
      type: GameType.spelling,
      answer: w.en.toLowerCase(),
      promptPics: w.hasEmoji ? [w.emoji] : const [],
      prompt: w.tr,
      speak: w.en,
      tokens: mixed,
      word: w,
    );
  }

  Question qMissingLetter(Word w) {
    final s = w.en.toLowerCase();
    final idx = 1 + rnd.nextInt(max(1, s.length - 1));
    final i = idx.clamp(0, s.length - 1);
    final letter = s[i];
    const abc = 'abcdefghijklmnopqrstuvwxyz';
    final others = _shuffled(abc.split('').where((c) => c != letter));
    return Question(
      type: GameType.missingLetter,
      answer: letter,
      prompt: '${s.substring(0, i)}_${s.substring(i + 1)}',
      promptPics: w.hasEmoji ? [w.emoji] : const [],
      speak: w.en,
      choices: _choicesWith(letter, others),
      missingIndex: i,
      word: w,
    );
  }

  Question qMatching(List<Word> ws) => Question(
        type: GameType.matching,
        answer: '',
        pairs: [for (final w in ws) (w.en, w.emoji)],
      );

  Question qTrueFalseWord(Word w) {
    final truth = rnd.nextBool();
    final shown = truth ? w : _distractorWords(w, needEmoji: true).first;
    return Question(
      type: GameType.trueFalse,
      answer: truth ? 'True' : 'False',
      promptPics: [shown.emoji],
      prompt: w.countable ? 'This is ${w.withArticle}.' : 'This is ${w.en}.',
      speak: w.countable ? 'This is ${w.withArticle}.' : 'This is ${w.en}.',
      choices: const ['True', 'False'],
      word: w,
    );
  }

  // ---------- cümle oyunları ----------
  List<String> _mix(List<String> t) {
    var m = _shuffled(t);
    for (var i = 0; i < 5 && m.join(' ') == t.join(' ') && t.length > 1; i++) {
      m = _shuffled(t);
    }
    return m;
  }

  Question qOrder(SentenceItem s, {bool listen = false}) => Question(
        type: listen ? GameType.listenOrder : GameType.sentenceOrder,
        answer: s.en,
        prompt: listen ? '' : (s.tr ?? ''),
        promptPics: s.pics,
        speak: s.en,
        tokens: _mix(s.tokens),
        sentence: s,
      );

  String _blanked(SentenceItem s) => s.en.replaceFirst(s.blank!, '____');

  Question qFill(SentenceItem s) => Question(
        type: GameType.fillBlank,
        answer: s.blank!,
        prompt: _blanked(s),
        promptPics: s.pics,
        speak: s.en,
        choices: _choicesWith(s.blank!, s.options),
        sentence: s,
      );

  Question qCorrect(SentenceItem s) {
    final wrong = [for (final o in s.options) s.en.replaceFirst(s.blank!, o)];
    return Question(
      type: GameType.correctSentence,
      answer: s.en,
      promptPics: s.pics,
      prompt: s.tr ?? '',
      choices: _choicesWith(s.en, wrong, 3),
      sentence: s,
    );
  }

  Question qMeaning(SentenceItem s) {
    final others = sentences.where((x) => x.tr != null && x.tr != s.tr).map((x) => x.tr!);
    return Question(
      type: GameType.sentenceMeaning,
      answer: s.tr!,
      prompt: s.en,
      speak: s.en,
      promptPics: s.pics,
      choices: _choicesWith(s.tr!, _shuffled(others), 3),
      sentence: s,
    );
  }

  Question qScene(SentenceItem s) => Question(
        type: GameType.prepScene,
        answer: s.blank!,
        prompt: _blanked(s),
        speak: s.en,
        scene: s.scene,
        choices: _choicesWith(s.blank!, s.options, 3),
        sentence: s,
      );

  Question qTrueFalseSentence(SentenceItem s) {
    final truth = rnd.nextBool();
    final text = truth ? s.en : s.en.replaceFirst(s.blank!, s.options.first);
    return Question(
      type: GameType.trueFalse,
      answer: truth ? 'True' : 'False',
      prompt: text,
      speak: text,
      scene: s.scene,
      promptPics: s.scene == null ? s.pics : const [],
      choices: const ['True', 'False'],
      sentence: s,
    );
  }

  // ---------- uygunluk ----------
  List<Word> get _spellWords => words.where((w) => _letters.hasMatch(w.en) && w.en.length >= 2 && w.en.length <= 9).toList();
  List<Word> get _missWords => words.where((w) => _letters.hasMatch(w.en) && w.en.length >= 3).toList();
  List<Word> get _trWords => words.where((w) => w.tr.isNotEmpty).toList();
  List<SentenceItem> get _orderable => sentences.where((s) => s.tokens.length >= 3 && s.tokens.length <= 10).toList();
  List<SentenceItem> get _blanks => sentences.where((s) => s.hasBlank).toList();
  List<SentenceItem> get _trSentences => sentences.where((s) => s.tr != null && s.tr!.isNotEmpty).toList();
  List<SentenceItem> get _scenes => sentences.where((s) => s.scene != null && s.hasBlank).toList();
  List<SentenceItem> get _tfSentences => sentences.where((s) => s.hasBlank && (s.scene != null || s.pics.length >= 2)).toList();

  bool available(GameType t) {
    switch (t) {
      case GameType.pictureChoice:
      case GameType.wordToPicture:
      case GameType.listenChoice:
      case GameType.balloonPop:
        return picWords.length >= 2;
      case GameType.matching:
        return picWords.length >= 3;
      case GameType.meaningEnTr:
      case GameType.meaningTrEn:
        return _trWords.length >= 2;
      case GameType.spelling:
        return _spellWords.isNotEmpty;
      case GameType.missingLetter:
        return _missWords.isNotEmpty;
      case GameType.trueFalse:
        return picWords.length >= 2 || _tfSentences.isNotEmpty;
      case GameType.sentenceOrder:
      case GameType.listenOrder:
        return _orderable.isNotEmpty;
      case GameType.fillBlank:
      case GameType.correctSentence:
        return _blanks.isNotEmpty;
      case GameType.sentenceMeaning:
        return _trSentences.length >= 2;
      case GameType.prepScene:
        return _scenes.isNotEmpty;
    }
  }

  List<GameType> get availableTypes => GameType.values.where(available).toList();

  GameRound? round(GameType t, int n) {
    if (!available(t)) return null;
    List<Question> qs;
    switch (t) {
      case GameType.pictureChoice:
        qs = _take(picWords, n).map(qPictureChoice).toList();
      case GameType.wordToPicture:
        qs = _take(picWords, n).map(qWordToPicture).toList();
      case GameType.listenChoice:
        qs = _take(picWords, n).map(qListenChoice).toList();
      case GameType.balloonPop:
        qs = _take(picWords, n).map(qBalloon).toList();
      case GameType.meaningEnTr:
        qs = _take(_trWords, n).map(qMeaningEnTr).toList();
      case GameType.meaningTrEn:
        qs = _take(_trWords, n).map(qMeaningTrEn).toList();
      case GameType.spelling:
        qs = _take(_spellWords, n).map(qSpelling).toList();
      case GameType.missingLetter:
        qs = _take(_missWords, n).map(qMissingLetter).toList();
      case GameType.matching:
        final boards = max(1, (n / 3).ceil());
        qs = [
          for (var i = 0; i < boards; i++) qMatching(_shuffled(picWords).take(min(4, picWords.length)).toList()),
        ];
      case GameType.trueFalse:
        final ss = _tfSentences;
        qs = ss.isNotEmpty && (picWords.length < 2 || rnd.nextBool())
            ? _take(ss, n).map(qTrueFalseSentence).toList()
            : _take(picWords, n).map(qTrueFalseWord).toList();
      case GameType.sentenceOrder:
        qs = _take(_orderable, n).map((s) => qOrder(s)).toList();
      case GameType.listenOrder:
        qs = _take(_orderable, n).map((s) => qOrder(s, listen: true)).toList();
      case GameType.fillBlank:
        qs = _take(_blanks, n).map(qFill).toList();
      case GameType.correctSentence:
        qs = _take(_blanks, n).map(qCorrect).toList();
      case GameType.sentenceMeaning:
        qs = _take(_trSentences, n).map(qMeaning).toList();
      case GameType.prepScene:
        qs = _take(_scenes, n).map(qScene).toList();
    }
    return GameRound(t, qs);
  }

  /// Oyunlar bittikten sonra gelen 10 soruluk test (hepsi çoktan seçmeli).
  List<Question> test([int n = 10]) {
    final makers = <Question Function()>[];
    if (picWords.length >= 2) {
      makers.add(() => qPictureChoice(_take(picWords, 1).first));
      makers.add(() => qListenChoice(_take(picWords, 1).first));
    }
    if (_trWords.length >= 2) {
      makers.add(() => qMeaningEnTr(_take(_trWords, 1).first));
      makers.add(() => qMeaningTrEn(_take(_trWords, 1).first));
    }
    if (_missWords.isNotEmpty) makers.add(() => qMissingLetter(_take(_missWords, 1).first));
    if (_blanks.isNotEmpty) {
      makers.add(() => qFill(_take(_blanks, 1).first));
      makers.add(() => qCorrect(_take(_blanks, 1).first));
    }
    if (_trSentences.length >= 2) makers.add(() => qMeaning(_take(_trSentences, 1).first));
    if (_scenes.isNotEmpty) makers.add(() => qScene(_take(_scenes, 1).first));
    if (makers.isEmpty) return [];
    final out = <Question>[];
    final seen = <String>{};
    var guard = 0;
    while (out.length < n && guard < 200) {
      guard++;
      final q = makers[out.length % makers.length == 0 ? rnd.nextInt(makers.length) : rnd.nextInt(makers.length)]();
      final key = '${q.type.name}|${q.prompt}|${q.answer}';
      if (!seen.add(key) && guard < 150) continue;
      out.add(q);
    }
    return out;
  }

  List<LearnCard> cards() => [
        for (final w in words) LearnCard(en: w.en, tr: w.tr, pics: w.hasEmoji ? [w.emoji] : const []),
        for (final s in sentences.take(8)) LearnCard(en: s.en, tr: s.tr, pics: s.pics),
      ];

  Lesson build() {
    final chosen = hw.games.map(GameType.byName).whereType<GameType>().where(available).toList();
    final types = chosen.isEmpty ? availableTypes : chosen;
    final n = hw.count.clamp(3, 12);
    final rounds = [for (final t in types) round(t, n)].whereType<GameRound>().where((r) => r.questions.isNotEmpty).toList();
    return Lesson(cards: cards(), rounds: rounds, test: test());
  }
}
