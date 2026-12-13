import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// Uygulamanın içindeki büyük içerik deposu.
class ContentBank {
  ContentBank._();

  static ContentBank? _instance;
  static ContentBank get I => _instance!;
  static bool get loaded => _instance != null;

  final List<WordGroup> groups = [];
  final Map<String, Word> words = {};
  final List<Verb> verbs = [];
  final Map<String, Verb> verbsById = {};
  final List<PlacePrep> placePreps = [];
  final List<SceneObject> sceneObjects = [];
  final List<SceneThing> sceneThings = [];
  final List<TimePrep> timePreps = [];
  final List<MovePrep> movePreps = [];
  final List<PhraseGroup> phraseGroups = [];

  static const wordFiles = [
    'assets/data/words1.txt',
    'assets/data/words2.txt',
    'assets/data/words3.txt',
    'assets/data/words4.txt',
  ];

  static Future<ContentBank> load() async {
    if (_instance != null) return _instance!;
    final texts = <String>[];
    for (final f in wordFiles) {
      texts.add(await rootBundle.loadString(f));
    }
    final verbs = await rootBundle.loadString('assets/data/verbs.txt');
    final preps = await rootBundle.loadString('assets/data/preps.txt');
    final phrases = await rootBundle.loadString('assets/data/phrases.txt');
    _instance = parse(wordTexts: texts, verbs: verbs, preps: preps, phrases: phrases);
    return _instance!;
  }

  /// Testlerde de kullanılabilen saf ayrıştırıcı.
  static ContentBank parse({
    required List<String> wordTexts,
    required String verbs,
    required String preps,
    required String phrases,
  }) {
    final b = ContentBank._();
    for (final t in wordTexts) {
      b._parseWords(t);
    }
    b._parseVerbs(verbs);
    b._parsePreps(preps);
    b._parsePhrases(phrases);
    _instance = b;
    return b;
  }

  static Iterable<String> _lines(String t) => t
      .split('\n')
      .map((l) => l.trimRight())
      .where((l) => l.trim().isNotEmpty && !(l.startsWith('#') && !l.startsWith('##')));

  void _parseWords(String text) {
    WordGroup? g;
    for (final line in _lines(text)) {
      if (line.startsWith('##')) {
        final p = line.substring(2).trim().split('|');
        g = WordGroup(p[0].trim(), p.length > 1 ? p[1].trim() : p[0], p.length > 2 ? p[2].trim() : '',
            p.length > 3 ? int.tryParse(p[3].trim()) ?? 1 : 1);
        groups.add(g);
        continue;
      }
      if (g == null) continue;
      final p = line.split('|');
      final raw = p[0].trim();
      final flags = (p.length > 4 ? p[4] : '').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
      var level = g.level;
      if (flags.contains('2')) level = 2;
      if (flags.contains('3')) level = 3;
      final w = Word(
        id: raw,
        en: raw.split('~').first.trim(),
        tr: p.length > 1 ? p[1].trim() : '',
        emoji: p.length > 2 ? p[2].trim() : '',
        pluralRaw: p.length > 3 ? p[3].trim() : '',
        flags: flags,
        groupId: g.id,
        level: level,
      );
      g.words.add(w);
      words.putIfAbsent(w.id, () => w);
    }
  }

  void _parseVerbs(String text) {
    for (final line in _lines(text)) {
      if (line.startsWith('##')) continue;
      final p = line.split('|');
      if (p.length < 7) continue;
      final v = Verb(
        base: p[0].trim(),
        s3: p[1].trim(),
        ing: p[2].trim(),
        past: p[3].trim(),
        tr: p[4].trim(),
        emoji: p[5].trim(),
        tags: p[6].split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet(),
        objects: p.length > 7
            ? p[7].split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()
            : const [],
      );
      verbs.add(v);
      verbsById[v.id] = v;
    }
  }

  void _parsePreps(String text) {
    String section = '';
    for (final line in _lines(text)) {
      if (line.startsWith('##')) {
        section = line.substring(2).trim().split('|').first.trim();
        continue;
      }
      final p = line.split('|').map((s) => s.trim()).toList();
      switch (section) {
        case 'place':
          placePreps.add(PlacePrep(p[0], p[1], p[2], int.tryParse(p[3]) ?? 1));
        case 'objects':
          sceneObjects.add(SceneObject(p[0], p[1], p[2], p[3]));
        case 'things':
          sceneThings.add(SceneThing(p[0], p[1], p[2]));
        case 'time':
          timePreps.add(TimePrep(p[0], p[1], p[2], int.tryParse(p[3]) ?? 1));
        case 'movement':
          movePreps.add(MovePrep(p[0], p[1], p[2], p[3], p[4]));
      }
    }
  }

  void _parsePhrases(String text) {
    PhraseGroup? g;
    for (final line in _lines(text)) {
      if (line.startsWith('##')) {
        final p = line.substring(2).trim().split('|');
        g = PhraseGroup(p[0].trim(), p[1].trim(), p[2].trim(), int.tryParse(p[3].trim()) ?? 1);
        phraseGroups.add(g);
        continue;
      }
      if (g == null) continue;
      final p = line.split('|');
      g.phrases.add(Phrase(p[0].trim(), p.length > 1 ? p[1].trim() : '', p.length > 2 ? p[2].trim() : '', g.id));
    }
  }

  WordGroup? group(String id) {
    for (final g in groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  List<Word> wordsOfGroups(Iterable<String> ids) =>
      [for (final id in ids) ...?group(id)?.words];

  int get wordCount => words.length;
  int get phraseCount => phraseGroups.fold(0, (a, g) => a + g.phrases.length);
}
