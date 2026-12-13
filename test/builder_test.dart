import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:english_class/content/bank.dart';
import 'package:english_class/content/structures.dart';
import 'package:english_class/data/models.dart';
import 'package:english_class/games/builder.dart';
import 'package:english_class/games/model.dart';

ContentBank loadBank() => ContentBank.parse(
      wordTexts: [for (var i = 1; i <= 4; i++) File('assets/data/words$i.txt').readAsStringSync()],
      verbs: File('assets/data/verbs.txt').readAsStringSync(),
      preps: File('assets/data/preps.txt').readAsStringSync(),
      phrases: File('assets/data/phrases.txt').readAsStringSync(),
    );

void main() {
  final bank = loadBank();

  test('depo büyük', () {
    expect(bank.wordCount, greaterThan(1000));
    expect(bank.verbs.length, greaterThan(90));
    expect(bank.phraseCount, greaterThan(150));
    expect(bank.placePreps.length, greaterThanOrEqualTo(9));
  });

  test('tüm yapılar geçerli cümle üretir', () {
    final g = Gen(bank, Random(1));
    final bad = <String>[];
    for (final s in structures) {
      for (var k = 0; k < 20; k++) {
        final items = s.gen(g);
        expect(items, isNotEmpty, reason: s.id);
        for (final it in items) {
          if (it.en.contains('null') || it.en.contains('  ')) bad.add('${s.id}: ${it.en}');
          if (it.blank != null && !it.en.contains(it.blank!)) bad.add('${s.id} blank yok: ${it.en} / ${it.blank}');
          if (it.options.contains(it.blank)) bad.add('${s.id} seçenek=cevap: ${it.en} ${it.options}');
          if (it.tr != null && it.tr!.contains('null')) bad.add('${s.id} tr: ${it.tr}');
        }
      }
    }
    expect(bad.toSet().take(30).toList(), isEmpty);
  });

  test('örnek cümleler', () {
    final g = Gen(bank, Random(5));
    for (final s in structures) {
      final it = s.gen(g).first;
      // ignore: avoid_print
      print('${s.id.padRight(20)} ${it.en}  |  ${it.tr ?? ''}  [${it.blank} / ${it.options.join(',')}]');
    }
  });

  test('ödevden en az 10 oyun ve 10 soruluk test', () {
    final hw = Homework(
      title: 'Hayvanlar ve edatlar',
      words: bank.group('pets')!.words.map((w) => w.id).toList() + bank.group('farm')!.words.take(6).map((w) => w.id).toList(),
      preps: ['place:in', 'place:on', 'place:under', 'time:at'],
      structures: ['to_be', 'can', 'there_is'],
      phrases: ['greetings'],
    );
    final b = LessonBuilder(bank, hw, seed: 3);
    final lesson = b.build();
    // ignore: avoid_print
    print('oyunlar: ${lesson.rounds.map((r) => r.type.name).join(', ')}');
    expect(lesson.rounds.length, greaterThanOrEqualTo(10));
    expect(lesson.test.length, 10);
    for (final r in lesson.rounds) {
      for (final q in r.questions) {
        if (q.isChoice) {
          expect(q.choices, contains(q.answer), reason: '${q.type} ${q.prompt}');
          expect(q.choices.toSet().length, q.choices.length, reason: '${q.type} ${q.choices}');
        }
        if (q.type == GameType.spelling || q.type == GameType.sentenceOrder) {
          expect(q.tokens, isNotEmpty);
        }
      }
    }
    for (final q in lesson.test) {
      expect(q.choices, contains(q.answer));
    }
  });

  test('sadece kelime ödevi de çalışır', () {
    final hw = Homework(title: 'Renkler', words: bank.group('colors')!.words.map((w) => w.id).toList());
    final l = LessonBuilder(bank, hw, seed: 1).build();
    expect(l.rounds.length, greaterThanOrEqualTo(9));
    expect(l.test.length, 10);
  });

  test('öğretmenin kendi içeriği', () {
    final hw = Homework(title: 'Benim', custom: [
      CustomItem('rocket', 'roket', '🚀'),
      CustomItem('planet', 'gezegen', '🪐'),
      CustomItem('star', 'yıldız', '⭐'),
      CustomItem('I like the moon.', 'Ayı severim.', '🌙'),
      CustomItem('The rocket is fast.', 'Roket hızlıdır.', '🚀'),
    ]);
    final l = LessonBuilder(bank, hw, seed: 2).build();
    expect(l.rounds, isNotEmpty);
    expect(l.test, isNotEmpty);
  });
}
