import 'dart:math';

import 'bank.dart';
import 'models.dart';

/// Öğretilebilecek cümle yapıları ve otomatik cümle üreticileri.
class Structure {
  const Structure(this.id, this.title, this.desc, this.example, this.emoji, this.level, this.gen);
  final String id;
  final String title;
  final String desc;
  final String example;
  final String emoji;
  final int level;
  final List<SentenceItem> Function(Gen g) gen;
}

class _Subj {
  const _Subj(this.en, this.be, this.have, this.third, this.pic);
  final String en, be, have, pic;
  final bool third;
}

const _subjects = [
  _Subj('I', 'am', 'have', false, '🙋'),
  _Subj('You', 'are', 'have', false, '👉'),
  _Subj('He', 'is', 'has', true, '👦'),
  _Subj('She', 'is', 'has', true, '👧'),
  _Subj('We', 'are', 'have', false, '👫'),
  _Subj('They', 'are', 'have', false, '👨‍👩‍👧'),
];

const _thirdNouns = [
  ['The boy', '👦'],
  ['The girl', '👧'],
  ['My mum', '👩'],
  ['My dad', '👨'],
  ['My friend', '🧒'],
  ['The teacher', '🧑‍🏫'],
  ['My grandma', '👵'],
];

const _numbers = ['one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten'];

const _notAdj = {'love', 'smile', 'laugh', 'cry', 'hug'};

List<Word> feelingAdjs(Gen g) => g.bank.group('feelings')!.words.where((w) => w.hasEmoji && !_notAdj.contains(w.en)).toList();

String possOf(String subj) {
  switch (subj) {
    case 'I':
      return 'my';
    case 'You':
      return 'your';
    case 'He':
    case 'The boy':
    case 'My dad':
      return 'his';
    case 'She':
    case 'The girl':
    case 'My mum':
    case 'My grandma':
      return 'her';
    case 'We':
      return 'our';
    default:
      return 'their';
  }
}

String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Üretici bağlamı: rastgelelik + öğretmenin seçtiği kelimeler.
class Gen {
  Gen(this.bank, this.rnd, {this.selected = const []});
  final ContentBank bank;
  final Random rnd;
  final List<Word> selected;

  T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];

  List<Word> pool(List<String> groupIds, {bool countable = false, bool emoji = true}) {
    bool ok(Word w) => (!countable || w.countable) && (!emoji || w.hasEmoji) && !w.en.contains(' ');
    final sel = selected.where(ok).where((w) => groupIds.isEmpty || groupIds.contains(w.groupId)).toList();
    if (sel.length >= 3) return sel;
    final selAny = selected.where(ok).toList();
    if (groupIds.isEmpty && selAny.length >= 3) return selAny;
    return bank.wordsOfGroups(groupIds).where(ok).toList();
  }

  List<String> others(String answer, List<String> all, [int n = 3]) {
    final l = all.where((e) => e.toLowerCase() != answer.toLowerCase()).toSet().toList()..shuffle(rnd);
    return l.take(n).toList();
  }
}

const _nounGroups = ['pets', 'farm', 'wild', 'sea', 'birds', 'insects', 'fruits', 'vegetables', 'food', 'toys', 'school', 'clothes', 'transport', 'furniture'];

final List<Structure> structures = [
  Structure('to_be', 'am / is / are', 'Olmak fiili: Ben mutluyum, o yorgun.', 'She is happy.', '😊', 1, (g) {
    final out = <SentenceItem>[];
    final adjs = feelingAdjs(g);
    for (var i = 0; i < 12; i++) {
      final s = g.pick(_subjects);
      final a = g.pick(adjs);
      out.add(SentenceItem(
        en: '${s.en} ${s.be} ${a.en}.',
        pics: [s.pic, a.emoji],
        blank: s.be,
        options: g.others(s.be, ['am', 'is', 'are']),
        source: 'to_be',
      ));
    }
    final nouns = g.pool(_nounGroups, countable: true);
    for (var i = 0; i < 8; i++) {
      final n = g.pick(nouns);
      final pl = g.rnd.nextBool();
      out.add(SentenceItem(
        en: pl ? 'They are ${n.plural}.' : 'It is ${n.withArticle}.',
        tr: pl ? 'Onlar ${n.tr}.' : 'O bir ${n.tr}.',
        pics: pl ? [n.emoji, n.emoji, n.emoji] : [n.emoji],
        blank: pl ? 'are' : 'is',
        options: pl ? ['is', 'am'] : ['are', 'am'],
        source: 'to_be',
      ));
    }
    return out;
  }),
  Structure('to_be_neg', "isn't / aren't / I'm not", 'Olumsuz: Ben üzgün değilim.', "He isn't sad.", '🙅', 2, (g) {
    final adjs = feelingAdjs(g);
    return [
      for (var i = 0; i < 12; i++)
        () {
          final s = g.pick(_subjects);
          final a = g.pick(adjs);
          final neg = s.be == 'am' ? 'am not' : s.be == 'is' ? "isn't" : "aren't";
          return SentenceItem(
            en: '${s.en} $neg ${a.en}.',
            pics: [s.pic, '🚫', a.emoji],
            blank: neg,
            options: g.others(neg, ['am not', "isn't", "aren't"], 2),
            source: 'to_be_neg',
          );
        }()
    ];
  }),
  Structure('to_be_q', 'Is he...? / Are you...?', 'Soru: Mutlu musun? Evet / Hayır.', 'Are you hungry?', '❓', 2, (g) {
    final adjs = feelingAdjs(g);
    return [
      for (var i = 0; i < 12; i++)
        () {
          final s = g.pick(_subjects.where((s) => s.en != 'I').toList());
          final a = g.pick(adjs);
          final be = cap(s.be);
          return SentenceItem(
            en: '$be ${s.en.toLowerCase()} ${a.en}?',
            pics: [s.pic, a.emoji, '❓'],
            blank: be,
            options: g.others(be, ['Am', 'Is', 'Are'], 2),
            source: 'to_be_q',
          );
        }()
    ];
  }),
  Structure('this_that', 'this / that / these / those', 'Yakındaki ve uzaktaki şeyleri göstermek.', 'These are apples.', '👇', 1, (g) {
    final nouns = g.pool(_nounGroups, countable: true);
    return [
      for (var i = 0; i < 16; i++)
        () {
          final n = g.pick(nouns);
          final kind = i % 4;
          final word = ['This', 'That', 'These', 'Those'][kind];
          final pl = kind >= 2;
          final near = kind == 0 || kind == 2;
          return SentenceItem(
            en: pl ? '$word are ${n.plural}.' : '$word is ${n.withArticle}.',
            tr: [
              'Bu bir ${n.tr}.',
              'Şu bir ${n.tr}.',
              'Bunlar ${n.tr}.',
              'Şunlar ${n.tr}.'
            ][kind],
            pics: pl ? [n.emoji, n.emoji, n.emoji] : [n.emoji],
            hint: near ? 'near' : 'far',
            blank: word,
            options: g.others(word, ['This', 'That', 'These', 'Those']),
            source: 'this_that',
          );
        }()
    ];
  }),
  Structure('there_is', 'there is / there are', 'Bir yerde bir şeyin var olduğunu söylemek.', 'There are three cats.', '🔢', 1, (g) {
    final nouns = g.pool(_nounGroups, countable: true);
    return [
      for (var i = 0; i < 14; i++)
        () {
          final n = g.pick(nouns);
          final c = 1 + g.rnd.nextInt(6);
          if (c == 1) {
            return SentenceItem(
              en: 'There is ${n.withArticle}.',
              tr: 'Bir ${n.tr} var.',
              pics: [n.emoji],
              blank: 'is',
              options: ['are', 'am'],
              source: 'there_is',
            );
          }
          final num = _numbers[c - 1];
          return SentenceItem(
            en: 'There are $num ${n.plural}.',
            tr: '${cap(_trNum[c - 1])} ${n.tr} var.',
            pics: List.filled(c, n.emoji),
            blank: g.rnd.nextBool() ? 'are' : num,
            options: [],
            source: 'there_is',
          );
        }()
    ].map((it) {
      if (it.options.isNotEmpty) return it;
      final b = it.blank!;
      final opts = b == 'are' ? ['is', 'am'] : g.others(b, _numbers.sublist(1, 7));
      return SentenceItem(en: it.en, tr: it.tr, pics: it.pics, blank: b, options: opts, source: it.source);
    }).toList();
  }),
  Structure('have_got', 'have got / has got', 'Sahip olmak: Bir kedim var.', 'She has got a dog.', '🤲', 1, (g) {
    final nouns = g.pool(['pets', 'toys', 'school', 'clothes'], countable: true);
    return [
      for (var i = 0; i < 14; i++)
        () {
          final s = g.rnd.nextInt(3) == 0
              ? _Subj(g.pick(_thirdNouns)[0], 'is', 'has', true, '🧒')
              : g.pick(_subjects);
          final n = g.pick(nouns);
          return SentenceItem(
            en: '${s.en} ${s.have} got ${n.withArticle}.',
            pics: [s.pic, n.emoji],
            blank: s.have,
            options: [s.have == 'has' ? 'have' : 'has', 'is'],
            source: 'have_got',
          );
        }()
    ];
  }),
  Structure('can', "can / can't", 'Yetenek: Kuş uçabilir, balık yürüyemez.', 'A fish can swim.', '🏊', 1, (g) {
    return [
      for (final c in _canFacts)
        SentenceItem(
          en: c[0],
          tr: c[1],
          pics: [c[2], c[0].contains("can't") ? '❌' : '✅'],
          blank: c[0].contains("can't") ? "can't" : 'can',
          options: [c[0].contains("can't") ? 'can' : "can't"],
          source: 'can',
        ),
      for (var i = 0; i < 6; i++)
        () {
          final v = g.pick(g.bank.verbs.where((v) => v.tags.contains('c')).toList());
          final s = g.pick(_subjects);
          final obj = v.objects.isEmpty ? '' : ' ${g.pick(v.objects)}';
          return SentenceItem(
            en: '${s.en} can ${v.base}$obj.',
            pics: [s.pic, v.emoji],
            blank: v.base,
            options: [v.s3, v.ing],
            source: 'can',
          );
        }(),
    ];
  }),
  Structure('present_cont', 'Present Continuous (-ing)', 'Şu an ne yapılıyor: Kedi uyuyor.', 'The girl is reading a book.', '🏃', 2, (g) {
    final vs = g.bank.verbs.where((v) => v.tags.contains('a') && v.level == 1).toList();
    return [
      for (var i = 0; i < 16; i++)
        () {
          final v = g.pick(vs);
          final useNoun = g.rnd.nextBool();
          final s = useNoun ? _Subj(g.pick(_thirdNouns)[0], 'is', 'has', true, '🧒') : g.pick(_subjects);
          final obj = v.objects.isEmpty ? '' : ' ${g.pick(v.objects)}';
          final askBe = g.rnd.nextBool();
          return SentenceItem(
            en: '${s.en} ${s.be} ${v.ing}$obj.',
            pics: [s.pic, v.emoji],
            blank: askBe ? s.be : v.ing,
            options: askBe ? g.others(s.be, ['am', 'is', 'are'], 2) : [v.base, v.s3],
            source: 'present_cont',
          );
        }()
    ];
  }),
  Structure('present_simple', 'Present Simple', 'Her gün yaptıklarımız: Ben futbol oynarım, o futbol oynar.', 'He plays football every day.', '🗓️', 2, (g) {
    final vs = g.bank.verbs.where((v) => v.tags.contains('r') && v.objects.isNotEmpty).toList();
    const times = ['every day', 'on Sundays', 'after school', 'every morning', 'at the weekend'];
    return [
      for (var i = 0; i < 16; i++)
        () {
          final v = g.pick(vs);
          final useNoun = g.rnd.nextInt(3) == 0;
          final s = useNoun ? _Subj(g.pick(_thirdNouns)[0], 'is', 'has', true, '🧒') : g.pick(_subjects);
          final verb = s.third ? v.s3 : v.base;
          final fixedObj = g.pick(v.objects).replaceAll('my ', '${possOf(s.en)} ');
          return SentenceItem(
            en: '${s.en} $verb $fixedObj ${g.pick(times)}.',
            pics: [s.pic, v.emoji, '📅'],
            blank: verb,
            options: [s.third ? v.base : v.s3, v.ing],
            source: 'present_simple',
          );
        }()
    ];
  }),
  Structure('present_simple_neg', "don't / doesn't", 'Olumsuz geniş zaman: Ben süt içmem.', "She doesn't like milk.", '👎', 2, (g) {
    final vs = g.bank.verbs.where((v) => v.tags.contains('r') && v.objects.isNotEmpty).toList();
    return [
      for (var i = 0; i < 12; i++)
        () {
          final v = g.pick(vs);
          final s = g.pick(_subjects);
          final neg = s.third ? "doesn't" : "don't";
          final obj = g.pick(v.objects).replaceAll('my ', '');
          return SentenceItem(
            en: '${s.en} $neg ${v.base} $obj.'.replaceAll('  ', ' '),
            pics: [s.pic, '🚫', v.emoji],
            blank: neg,
            options: [s.third ? "don't" : "doesn't", "isn't"],
            source: 'present_simple_neg',
          );
        }()
    ];
  }),
  Structure('imperative', 'Komut cümleleri', 'Sınıf komutları: Kapıyı aç. Koşma.', 'Open the door.', '👉', 1, (g) {
    final vs = g.bank.verbs.where((v) => v.tags.contains('k')).toList();
    final all = vs.map((v) => v.base).toList();
    return [
      for (var i = 0; i < 14; i++)
        () {
          final v = g.pick(vs);
          final obj = v.objects.isEmpty ? '' : ' ${g.pick(v.objects)}';
          final neg = i % 4 == 3;
          final verbWord = neg ? v.base : cap(v.base.split(' ').first);
          final rest = v.base.contains(' ') ? ' ${v.base.split(' ').skip(1).join(' ')}' : '';
          final en = neg ? "Don't ${v.base}$obj." : '$verbWord$rest$obj.';
          return SentenceItem(
            en: en,
            pics: [v.emoji, if (neg) '🚫'],
            blank: neg ? "Don't" : verbWord,
            options: neg ? ['Not', "Doesn't"] : g.others(verbWord, all.map((e) => cap(e.split(' ').first)).toList(), 2),
            source: 'imperative',
          );
        }()
    ];
  }),
  Structure('like', 'like / likes / love', 'Sevdiklerimiz: Ben elma severim, o muz sever.', 'He likes bananas.', '👍', 1, (g) {
    final nouns = g.pool(['fruits', 'vegetables', 'food', 'drinks', 'pets', 'sports'], emoji: true);
    return [
      for (var i = 0; i < 14; i++)
        () {
          final n = g.pick(nouns);
          final s = g.pick(_subjects);
          final pos = g.rnd.nextInt(3) != 0;
          final obj = n.countable ? n.plural : n.en;
          final verb = pos ? (s.third ? 'likes' : 'like') : (s.third ? "doesn't like" : "don't like");
          final blankWord = pos ? verb : (s.third ? "doesn't" : "don't");
          return SentenceItem(
            en: '${s.en} $verb $obj.',
            pics: [s.pic, n.emoji, pos ? '👍' : '👎'],
            blank: blankWord,
            options: pos ? [s.third ? 'like' : 'likes', 'liking'] : [s.third ? "don't" : "doesn't", "isn't"],
            source: 'like',
          );
        }()
    ];
  }),
  Structure('want_to', 'want / wants to', 'İstekler: Yüzmek istiyorum.', 'I want to swim.', '🙏', 2, (g) {
    final vs = g.bank.verbs.where((v) => v.tags.contains('a') && v.level == 1).toList();
    return [
      for (var i = 0; i < 12; i++)
        () {
          final v = g.pick(vs);
          final s = g.pick(_subjects);
          final w = s.third ? 'wants' : 'want';
          final obj = v.objects.isEmpty ? '' : ' ${g.pick(v.objects).replaceAll('my ', 'the ')}';
          return SentenceItem(
            en: '${s.en} $w to ${v.base}$obj.',
            pics: [s.pic, '💭', v.emoji],
            blank: w,
            options: [s.third ? 'want' : 'wants', 'wanting'],
            source: 'want_to',
          );
        }()
    ];
  }),
  Structure('past_simple', 'Past Simple (geçmiş zaman)', 'Dün ne yaptık: Dün futbol oynadım.', 'Yesterday I played football.', '⏪', 3, (g) {
    final vs = g.bank.verbs.where((v) => v.objects.isNotEmpty && v.level == 1).toList();
    const whens = ['Yesterday', 'Last week', 'Last night', 'Last Sunday'];
    return [
      for (var i = 0; i < 16; i++)
        () {
          final v = g.pick(vs);
          final s = g.pick(_subjects);
          final obj = g.pick(v.objects).replaceAll('my ', s.en == 'I' ? 'my ' : 'the ');
          return SentenceItem(
            en: '${g.pick(whens)} ${s.en == 'I' ? 'I' : s.en.toLowerCase()} ${v.past} $obj.',
            pics: ['📅', s.pic, v.emoji],
            blank: v.past,
            options: g.others(v.past, [v.base, v.s3, v.ing]),
            source: 'past_simple',
          );
        }()
    ];
  }),
  Structure('going_to', 'going to (gelecek plan)', 'Yapacaklarımız: Yüzmeye gideceğim.', 'We are going to play football.', '🔜', 3, (g) {
    final vs = g.bank.verbs.where((v) => v.tags.contains('a') && v.level == 1).toList();
    return [
      for (var i = 0; i < 12; i++)
        () {
          final v = g.pick(vs);
          final s = g.pick(_subjects);
          final obj = v.objects.isEmpty ? '' : ' ${g.pick(v.objects).replaceAll('my ', 'the ')}';
          return SentenceItem(
            en: '${s.en} ${s.be} going to ${v.base}$obj tomorrow.',
            pics: ['🔜', s.pic, v.emoji],
            blank: s.be,
            options: g.others(s.be, ['am', 'is', 'are'], 2),
            source: 'going_to',
          );
        }()
    ];
  }),
  Structure('plurals', 'Tekil / çoğul', 'Bir kedi, iki kedi: cat → cats, mouse → mice.', 'I can see two mice.', '🐭', 1, (g) {
    final nouns = g.pool(_nounGroups, countable: true);
    return [
      for (var i = 0; i < 14; i++)
        () {
          final n = g.pick(nouns);
          final c = 2 + g.rnd.nextInt(5);
          final wrong = {'${n.en}s', '${n.en}es', n.en}..remove(n.plural);
          return SentenceItem(
            en: 'I can see ${_numbers[c - 1]} ${n.plural}.',
            tr: '${cap(_trNum[c - 1])} ${n.tr} görüyorum.',
            pics: List.filled(c, n.emoji),
            blank: n.plural,
            options: wrong.take(2).toList(),
            source: 'plurals',
          );
        }()
    ];
  }),
  Structure('articles', 'a / an', 'Ünlü harfle başlayan kelimeden önce "an": an apple.', 'It is an orange.', '🅰️', 1, (g) {
    final nouns = g.pool(_nounGroups, countable: true);
    final vowel = nouns.where((n) => n.article == 'an').toList();
    return [
      for (var i = 0; i < 14; i++)
        () {
          final n = (i.isOdd && vowel.isNotEmpty) ? g.pick(vowel) : g.pick(nouns);
          return SentenceItem(
            en: 'It is ${n.article} ${n.en}.',
            tr: 'O bir ${n.tr}.',
            pics: [n.emoji],
            blank: n.article,
            options: [n.article == 'a' ? 'an' : 'a'],
            source: 'articles',
          );
        }()
    ];
  }),
  Structure('adj_noun', 'Sıfat + isim (renkler)', 'Sıfat ismin önüne gelir: a red ball.', 'I have got a blue car.', '🎨', 1, (g) {
    final colors = g.bank.group('colors')!.words.where((w) => w.hasEmoji).toList();
    const things = [
      ['ball', 'top', '⚽'],
      ['car', 'araba', '🚗'],
      ['hat', 'şapka', '👒'],
      ['balloon', 'balon', '🎈'],
      ['bag', 'çanta', '🎒'],
      ['T-shirt', 'tişört', '👕'],
      ['kite', 'uçurtma', '🪁'],
      ['pencil', 'kalem', '✏️'],
    ];
    return [
      for (var i = 0; i < 14; i++)
        () {
          final c = g.pick(colors);
          final t = g.pick(things);
          final art = startsWithVowelSound(c.en) ? 'an' : 'a';
          return SentenceItem(
            en: 'I have got $art ${c.en} ${t[0]}.',
            tr: '${cap(c.tr)} bir ${t[1]}ım var.'.replaceAll('topım', 'topum').replaceAll('kalemım', 'kalemim').replaceAll('tişörtım', 'tişörtüm').replaceAll('uçurtmaım', 'uçurtmam').replaceAll('şapkaım', 'şapkam').replaceAll('balonım', 'balonum').replaceAll('çantaım', 'çantam').replaceAll('arabaım', 'arabam'),
            pics: [c.emoji, t[2]],
            blank: c.en,
            options: g.others(c.en, colors.map((e) => e.en).toList(), 2),
            source: 'adj_noun',
          );
        }()
    ];
  }),
  Structure('comparatives', 'Karşılaştırma (-er than)', 'Fil fareden daha büyüktür: bigger than.', 'An elephant is bigger than a mouse.', '⚖️', 3, (g) {
    return [
      for (final c in _comparisons)
        SentenceItem(
          en: c[0],
          tr: c[1],
          pics: [c[2], '⚖️', c[3]],
          blank: c[4],
          options: [c[5], c[6]],
          source: 'comparatives',
        )
    ];
  }),
  Structure('possessive', 'my / your / his / her', 'Sahiplik sıfatları: Bu onun (erkek) çantası.', 'This is her bag.', '🎒', 1, (g) {
    final nouns = g.pool(['school', 'toys', 'clothes', 'pets'], countable: true);
    const owners = [
      ['my', '🙋', 'benim'],
      ['your', '👉', 'senin'],
      ['his', '👦', 'onun (erkek)'],
      ['her', '👧', 'onun (kız)'],
      ['our', '👫', 'bizim'],
      ['their', '👨‍👩‍👧', 'onların'],
    ];
    return [
      for (var i = 0; i < 14; i++)
        () {
          final n = g.pick(nouns);
          final o = g.pick(owners);
          return SentenceItem(
            en: 'This is ${o[0]} ${n.en}.',
            pics: [o[1], '➡️', n.emoji],
            hint: o[2],
            blank: o[0],
            options: g.others(o[0], owners.map((e) => e[0]).toList(), 2),
            source: 'possessive',
          );
        }()
    ];
  }),
  Structure('question_words', 'Soru kelimeleri', 'What, Where, Who, When, How many...', 'Where is my cat?', '❓', 2, (g) {
    return [
      for (final q in _questions)
        SentenceItem(
          en: q[0],
          tr: q[1],
          pics: [q[2]],
          hint: q[3],
          blank: q[0].split(' ').first,
          options: g.others(q[0].split(' ').first, ['What', 'Where', 'Who', 'When', 'How', 'Why'], 2),
          source: 'question_words',
        )
    ];
  }),
  Structure('prep_place', 'Yer edatları (in, on, under...)', 'Nerede? Kedi masanın altında.', 'The cat is under the table.', '📦', 1, (g) => placeSentences(g)),
  Structure('prep_time', 'Zaman edatları (at, on, in)', 'at seven o\'clock, on Monday, in summer', 'I play football on Monday.', '⏰', 2, (g) {
    final tp = g.bank.timePreps;
    const frames = [
      ['I play outside', 'Dışarıda oynarım'],
      ['We go to the park', 'Parka gideriz'],
      ['I read a book', 'Kitap okurum'],
      ['We have a party', 'Parti yaparız'],
    ];
    return [
      for (var i = 0; i < 16; i++)
        () {
          final t = g.pick(tp);
          final f = g.pick(frames);
          return SentenceItem(
            en: '${f[0]} ${t.prep} ${t.phrase}.',
            tr: '${cap(t.tr)} ${f[1].toLowerCase()}.',
            pics: [t.prep == 'at' ? '🕖' : t.prep == 'on' ? '📅' : '🗓️'],
            blank: t.prep,
            options: g.others(t.prep, ['at', 'on', 'in'], 2),
            source: 'prep_time',
          );
        }()
    ];
  }),
  Structure('prep_move', 'Hareket edatları (into, over...)', 'Kedi kutunun içine atlar.', 'The horse jumps over the fence.', '➡️', 3, (g) {
    final mp = g.bank.movePreps;
    return [
      for (final m in mp)
        SentenceItem(
          en: m.sentence,
          tr: m.sentenceTr,
          pics: [m.emoji],
          blank: m.en,
          options: g.others(m.en, mp.map((e) => e.en).toList(), 2),
          source: 'prep_move',
        )
    ].where((s) => s.en.contains(' ${s.blank} ')).toList();
  }),
];

/// Yer edatı cümleleri (sahneli).
List<SentenceItem> placeSentences(Gen g, {List<String>? prepFilter}) {
  final things = g.bank.sceneThings;
  final objs = g.bank.sceneObjects;
  var preps = g.bank.placePreps;
  if (prepFilter != null && prepFilter.isNotEmpty) {
    preps = preps.where((p) => prepFilter.contains(p.en)).toList();
    if (preps.isEmpty) preps = g.bank.placePreps;
  }
  final all = g.bank.placePreps.map((p) => p.en).toList();
  final out = <SentenceItem>[];
  for (var i = 0; i < 18; i++) {
    final p = preps[i % preps.length];
    final t = g.pick(things);
    final fit = switch (p.en) {
      'in' => objs.where((x) => const {'box', 'basket', 'bag', 'car', 'house', 'tree'}.contains(x.en)).toList(),
      'under' => objs.where((x) => const {'bed', 'chair', 'sofa', 'car', 'tree'}.contains(x.en)).toList(),
      _ => objs,
    };
    final o = g.pick(fit.isEmpty ? objs : fit);
    if (p.en == 'between') {
      final o2 = g.pick(objs.where((x) => x.en != o.en).toList());
      out.add(SentenceItem(
        en: 'The ${t.en} is between the ${o.en} and the ${o2.en}.',
        tr: '${cap(t.tr)} ${o.tr} ile ${o2.gen} arasında.',
        pics: [t.emoji, o.emoji, o2.emoji],
        scene: Scene(thing: t.emoji, object: o.emoji, object2: o2.emoji, prep: p.en),
        blank: 'between',
        options: g.others('between', all, 2),
        source: 'prep_place',
      ));
      continue;
    }
    out.add(SentenceItem(
      en: 'The ${t.en} is ${p.en} the ${o.en}.',
      tr: '${cap(t.tr)} ${o.gen} ${p.tr}.',
      pics: [t.emoji, o.emoji],
      scene: Scene(thing: t.emoji, object: o.emoji, prep: p.en),
      blank: p.en,
      options: g.others(p.en, all.where((e) => e != 'between').toList(), 2),
      source: 'prep_place',
    ));
  }
  return out;
}


const _trNum = ['bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz', 'on'];

const _canFacts = [
  ['A fish can swim.', 'Balık yüzebilir.', '🐟'],
  ["A fish can't walk.", 'Balık yürüyemez.', '🐟'],
  ['A bird can fly.', 'Kuş uçabilir.', '🐦'],
  ["A dog can't fly.", 'Köpek uçamaz.', '🐶'],
  ['A dog can run.', 'Köpek koşabilir.', '🐶'],
  ['A cat can climb.', 'Kedi tırmanabilir.', '🐱'],
  ["An elephant can't fly.", 'Fil uçamaz.', '🐘'],
  ['A frog can jump.', 'Kurbağa zıplayabilir.', '🐸'],
  ['A kangaroo can jump.', 'Kanguru zıplayabilir.', '🦘'],
  ["A penguin can't fly.", 'Penguen uçamaz.', '🐧'],
  ['A penguin can swim.', 'Penguen yüzebilir.', '🐧'],
  ['A monkey can climb.', 'Maymun tırmanabilir.', '🐒'],
  ["A snake can't walk.", 'Yılan yürüyemez.', '🐍'],
  ['A horse can run fast.', 'At hızlı koşabilir.', '🐴'],
  ["A turtle can't run fast.", 'Kaplumbağa hızlı koşamaz.', '🐢'],
  ['A duck can swim.', 'Ördek yüzebilir.', '🦆'],
  ["A cow can't climb trees.", 'İnek ağaca tırmanamaz.', '🐄'],
  ['A parrot can talk.', 'Papağan konuşabilir.', '🦜'],
];

const _comparisons = [
  ['An elephant is bigger than a mouse.', 'Fil fareden daha büyüktür.', '🐘', '🐭', 'bigger', 'smaller', 'big'],
  ['A mouse is smaller than a cat.', 'Fare kediden daha küçüktür.', '🐭', '🐱', 'smaller', 'bigger', 'small'],
  ['A giraffe is taller than a horse.', 'Zürafa attan daha uzundur.', '🦒', '🐴', 'taller', 'shorter', 'tall'],
  ['A cheetah is faster than a turtle.', 'Çita kaplumbağadan daha hızlıdır.', '🐆', '🐢', 'faster', 'slower', 'fast'],
  ['A snail is slower than a rabbit.', 'Salyangoz tavşandan daha yavaştır.', '🐌', '🐰', 'slower', 'faster', 'slow'],
  ['A whale is heavier than a dolphin.', 'Balina yunustan daha ağırdır.', '🐋', '🐬', 'heavier', 'lighter', 'heavy'],
  ['A snake is longer than a worm.', 'Yılan solucandan daha uzundur.', '🐍', '🪱', 'longer', 'shorter', 'long'],
  ['The sun is hotter than the moon.', 'Güneş aydan daha sıcaktır.', '☀️', '🌙', 'hotter', 'colder', 'hot'],
  ['Ice cream is colder than tea.', 'Dondurma çaydan daha soğuktur.', '🍦', '☕', 'colder', 'hotter', 'cold'],
  ['My grandpa is older than my dad.', 'Dedem babamdan daha yaşlıdır.', '👴', '👨', 'older', 'younger', 'old'],
  ['A baby is younger than a boy.', 'Bebek bir erkek çocuktan daha küçüktür.', '👶', '👦', 'younger', 'older', 'young'],
  ['A lion is stronger than a cat.', 'Aslan kediden daha güçlüdür.', '🦁', '🐱', 'stronger', 'weaker', 'strong'],
  ['A plane is faster than a car.', 'Uçak arabadan daha hızlıdır.', '✈️', '🚗', 'faster', 'slower', 'fast'],
  ['A mountain is higher than a hill.', 'Dağ tepeden daha yüksektir.', '🏔️', '⛰️', 'higher', 'lower', 'high'],
];

const _questions = [
  ['What is your name?', 'Adın ne?', '📛', 'My name is Ali.'],
  ['Where is my cat?', 'Kedim nerede?', '🐱', 'It is under the bed.'],
  ['Who is she?', 'O kim?', '👩', 'She is my mother.'],
  ['When is your birthday?', 'Doğum günün ne zaman?', '🎂', 'It is in May.'],
  ['How old are you?', 'Kaç yaşındasın?', '🎈', 'I am eight.'],
  ['What colour is the sky?', 'Gökyüzü ne renk?', '🌤️', 'It is blue.'],
  ['Where do you live?', 'Nerede yaşıyorsun?', '🏠', 'I live in Ankara.'],
  ['Who is your teacher?', 'Öğretmenin kim?', '🧑‍🏫', 'Mrs Smith is my teacher.'],
  ['What do you like?', 'Neyi seversin?', '❤️', 'I like apples.'],
  ['When do you get up?', 'Ne zaman kalkarsın?', '⏰', 'At seven o\'clock.'],
  ['How are you?', 'Nasılsın?', '🙂', 'I am fine.'],
  ['Why are you sad?', 'Neden üzgünsün?', '😢', 'Because I am ill.'],
  ['What is this?', 'Bu ne?', '❓', 'It is a pencil.'],
  ['Where are my shoes?', 'Ayakkabılarım nerede?', '👟', 'They are next to the door.'],
];
