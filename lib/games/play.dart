import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../content/bank.dart';
import '../data/models.dart';
import '../ui/pic.dart';
import '../ui/sound.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'builder.dart';
import 'model.dart';
import 'scene.dart';

const _cheersOk = ['Great job!', 'Super!', 'Well done!', 'Harikasın!', 'Awesome!', 'Bravo!', 'Excellent!', 'Süpersin!', 'Yes! Correct!', 'Fantastic!'];
const _cheersNo = ['Oops! Tekrar bakalım.', 'Not quite!', 'Neredeyse!', 'Try again next time!', 'Sorun yok, öğreniyoruz!'];

class LessonOutcome {
  LessonOutcome({required this.testScore, required this.testTotal, required this.gameScore, required this.gameTotal, required this.stars, required this.wrong, required this.learned});
  final int testScore, testTotal, gameScore, gameTotal, stars;
  final List<String> wrong;
  final List<String> learned;
  int get earnedStars => stars * 2 + testScore + (gameScore ~/ 5);
}

int starsFor(int score, int total) {
  if (total == 0) return 0;
  final r = score / total;
  if (r >= 0.9) return 3;
  if (r >= 0.7) return 2;
  if (r >= 0.5) return 1;
  return 0;
}

enum _Phase { intro, learn, roundIntro, playing, testIntro, test, result }

/// Ödevi oynatır: öğrenme kartları, oyunlar, en sonda 10 soruluk test.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.hw, this.practice = false, this.onFinish});
  final Homework hw;
  final bool practice;
  final Future<void> Function(LessonOutcome o)? onFinish;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final LessonBuilder builder = LessonBuilder(ContentBank.I, widget.hw);
  late final Lesson lesson = builder.build();
  _Phase phase = _Phase.intro;
  int roundIx = 0, qIx = 0, testIx = 0, cardIx = 0;
  int gameScore = 0, gameTotal = 0, testScore = 0;
  final wrong = <String>[];
  LessonOutcome? outcome;
  bool saving = false;
  String? cheer;
  bool cheerOk = true;
  int confettiKey = 0;

  @override
  void initState() {
    super.initState();
    Sound.I.music('menu');
  }

  @override
  void dispose() {
    Sound.I.music('menu');
    super.dispose();
  }

  void _go(_Phase p) {
    setState(() => phase = p);
    if (p == _Phase.playing || p == _Phase.roundIntro) Sound.I.music('game');
    if (p == _Phase.test || p == _Phase.testIntro) Sound.I.music('test');
  }

  void _answered(Question q, bool ok, {bool test = false}) {
    setState(() {
      cheer = ok ? _cheersOk[Random().nextInt(_cheersOk.length)] : _cheersNo[Random().nextInt(_cheersNo.length)];
      cheerOk = ok;
      if (ok) confettiKey++;
      if (test) {
        if (ok) testScore++;
      } else {
        gameTotal++;
        if (ok) gameScore++;
      }
      if (!ok) {
        final w = q.word?.en ?? q.sentence?.blank ?? q.sentence?.en ?? q.answer;
        if (w.isNotEmpty) wrong.add(w);
      }
    });
    Sound.I.sfx(ok ? Sfx.correct : Sfx.wrong);
  }

  void _next({bool test = false}) {
    setState(() => cheer = null);
    if (test) {
      if (testIx + 1 < lesson.test.length) {
        setState(() => testIx++);
      } else {
        _finish();
      }
      return;
    }
    final r = lesson.rounds[roundIx];
    if (qIx + 1 < r.questions.length) {
      setState(() => qIx++);
    } else if (roundIx + 1 < lesson.rounds.length) {
      setState(() {
        roundIx++;
        qIx = 0;
      });
      _go(_Phase.roundIntro);
    } else {
      _go(lesson.test.isEmpty ? _Phase.result : _Phase.testIntro);
      if (lesson.test.isEmpty) _finish();
    }
  }

  Future<void> _finish() async {
    final total = lesson.test.length;
    final st = starsFor(testScore, total);
    outcome = LessonOutcome(
      testScore: testScore,
      testTotal: total,
      gameScore: gameScore,
      gameTotal: gameTotal,
      stars: st,
      wrong: wrong,
      learned: builder.words.map((w) => w.id).toList(),
    );
    _go(_Phase.result);
    Sound.I.music(null);
    Sound.I.sfx(st >= 2 ? Sfx.applause : Sfx.win);
    if (st >= 1) Future.delayed(const Duration(milliseconds: 700), () => Sound.I.sfx(Sfx.star));
    if (widget.onFinish != null) {
      setState(() => saving = true);
      try {
        await widget.onFinish!(outcome!);
      } catch (_) {}
      if (mounted) setState(() => saving = false);
    }
  }

  double get progress {
    final totalQ = lesson.rounds.fold<int>(0, (a, r) => a + r.questions.length) + lesson.test.length;
    if (totalQ == 0) return 0;
    var done = 0;
    for (var i = 0; i < roundIx; i++) {
      done += lesson.rounds[i].questions.length;
    }
    if (phase == _Phase.playing) done += qIx;
    if (phase.index >= _Phase.testIntro.index) done = lesson.rounds.fold<int>(0, (a, r) => a + r.questions.length) + (phase == _Phase.test ? testIx : 0);
    if (phase == _Phase.result) return 1;
    return done / totalQ;
  }

  Future<bool> _askQuit() async {
    if (phase == _Phase.result || phase == _Phase.intro) return true;
    return confirm(context, 'Oyundan çıkılsın mı?', 'İlerlemen kaydedilmeyecek.', yes: 'Çık', no: 'Devam et');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        if (await _askQuit() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: Bg(
          colors: phase == _Phase.test || phase == _Phase.testIntro ? const [Color(0xFFDDF3FF), Color(0xFFE9E3FF)] : const [Color(0xFFFFE8C2), Color(0xFFEBDDFF)],
          child: SafeArea(
            child: Stack(children: [
              Column(children: [
                _header(),
                Expanded(child: Narrow(child: _body())),
              ]),
              if (confettiKey > 0) Positioned.fill(child: Confetti(key: ValueKey(confettiKey), duration: const Duration(milliseconds: 1400))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 4),
      child: Row(children: [
        RoundIcon(
          icon: Icons.close_rounded,
          onTap: () async {
            if (await _askQuit() && mounted) Navigator.of(context).pop();
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 400),
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 16,
                backgroundColor: Colors.white,
                valueColor: AlwaysStoppedAnimation(phase == _Phase.test ? C.blue : C.green),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Pic('⭐', size: 30),
        const SizedBox(width: 4),
        Text('${gameScore + testScore}', style: const TextStyle(fontFamily: 'Fredoka', fontSize: 22, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _body() {
    switch (phase) {
      case _Phase.intro:
        return _intro();
      case _Phase.learn:
        return _learn();
      case _Phase.roundIntro:
        return _roundIntro();
      case _Phase.playing:
        final r = lesson.rounds[roundIx];
        return _questionView(r.questions[qIx], false, key: ValueKey('r$roundIx-$qIx'));
      case _Phase.testIntro:
        return _testIntro();
      case _Phase.test:
        return _questionView(lesson.test[testIx], true, key: ValueKey('t$testIx'));
      case _Phase.result:
        return _result();
    }
  }

  Widget _questionView(Question q, bool test, {Key? key}) {
    final title = test ? 'Test • Soru ${testIx + 1} / ${lesson.test.length}' : '${q.type.title} • ${qIx + 1} / ${lesson.rounds[roundIx].questions.length}';
    return Column(key: key, children: [
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 4),
        child: Text(title, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 18, fontWeight: FontWeight.w600, color: C.purpleDark)),
      ),
      Expanded(
        child: QuestionView(
          q: q,
          test: test,
          onAnswered: (ok) => _answered(q, ok, test: test),
          onNext: () => _next(test: test),
        ),
      ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: cheer == null
            ? const SizedBox(height: 8)
            : Padding(
                key: ValueKey(cheer),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SpeechBubble(text: cheer!, size: 64, emoji: cheerOk ? '🦉' : '🦉'),
              ),
      ),
    ]);
  }

  Widget _intro() {
    final rounds = lesson.rounds;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Center(child: Mascot(size: 130)),
      const SizedBox(height: 8),
      Text(widget.hw.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 6),
      Text(
        rounds.isEmpty ? 'Bu ödevde oynanacak içerik bulunamadı.' : '${rounds.length} oyun ve ${lesson.test.length} soruluk test seni bekliyor!',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.soft),
      ),
      const SizedBox(height: 16),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
        for (final r in rounds)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Pic(r.type.emoji, size: 26),
              const SizedBox(width: 6),
              Text(r.type.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
      ]),
      const SizedBox(height: 24),
      if (lesson.cards.isNotEmpty)
        Btn3D(
          color: C.orange,
          expand: true,
          onTap: () => _go(_Phase.learn),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [Pic('📖', size: 30), SizedBox(width: 10), Text('Önce Öğren')]),
        ),
      const SizedBox(height: 14),
      if (rounds.isNotEmpty)
        Btn3D(
          color: C.green,
          expand: true,
          onTap: () => _go(_Phase.roundIntro),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [Pic('🎮', size: 30), SizedBox(width: 10), Text('Oyunlara Başla')]),
        ),
    ]);
  }

  Widget _learn() {
    final cards = lesson.cards;
    final c = cards[cardIx];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text('Öğren • ${cardIx + 1} / ${cards.length}', style: const TextStyle(fontFamily: 'Fredoka', fontSize: 18, color: C.purpleDark)),
        const SizedBox(height: 10),
        Expanded(child: FlipCard(key: ValueKey(cardIx), card: c)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Btn3D(
              color: C.blue,
              onTap: cardIx == 0 ? null : () => setState(() => cardIx--),
              child: const Icon(Icons.arrow_back_rounded, size: 30),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Btn3D(
              color: C.green,
              onTap: () {
                if (cardIx + 1 < cards.length) {
                  setState(() => cardIx++);
                } else {
                  _go(lesson.rounds.isEmpty ? _Phase.testIntro : _Phase.roundIntro);
                }
              },
              child: Text(cardIx + 1 < cards.length ? 'Sonraki' : 'Oyunlara Geç'),
            ),
          ),
        ]),
        TextButton(onPressed: () => _go(_Phase.roundIntro), child: const Text('Kartları geç', style: TextStyle(fontWeight: FontWeight.w800))),
      ]),
    );
  }

  Widget _roundIntro() {
    final r = lesson.rounds[roundIx];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Oyun ${roundIx + 1} / ${lesson.rounds.length}', style: const TextStyle(fontFamily: 'Fredoka', fontSize: 20, color: C.purpleDark)),
          const SizedBox(height: 10),
          FloatingPic(r.type.emoji, size: 140),
          const SizedBox(height: 10),
          Text(r.type.title, style: Theme.of(context).textTheme.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(r.type.howTo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.soft)),
          const SizedBox(height: 28),
          Btn3D(
            color: C.green,
            onTap: () {
              setState(() => qIx = 0);
              _go(_Phase.playing);
            },
            child: const Padding(padding: EdgeInsets.symmetric(horizontal: 30), child: Text('Hadi Oyna!')),
          ),
        ]),
      ),
    );
  }

  Widget _testIntro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const FloatingPic('📝', size: 140),
          const SizedBox(height: 12),
          Text('Test Zamanı!', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 8),
          Text('Oyunlarda öğrendiklerinle ${lesson.test.length} soruyu cevapla. Sonucun öğretmenine gidecek.',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.soft)),
          const SizedBox(height: 28),
          Btn3D(
            color: C.blue,
            onTap: () {
              setState(() => testIx = 0);
              _go(_Phase.test);
            },
            child: const Padding(padding: EdgeInsets.symmetric(horizontal: 30), child: Text('Teste Başla')),
          ),
        ]),
      ),
    );
  }

  Widget _result() {
    final o = outcome;
    if (o == null) return const Center(child: CircularProgressIndicator());
    final msg = o.stars == 3
        ? 'Muhteşemsin! Tam bir İngilizce yıldızısın!'
        : o.stars == 2
            ? 'Çok iyi! Biraz daha çalışırsan 3 yıldız senin!'
            : o.stars == 1
                ? 'İyi başlangıç! Tekrar oynayarak daha iyi olacaksın.'
                : 'Hiç sorun değil! Tekrar dene, birlikte öğreniyoruz.';
    return Stack(children: [
      ListView(padding: const EdgeInsets.all(24), children: [
        const Center(child: Mascot(size: 140)),
        Text(o.testTotal > 0 ? 'Test Sonucun' : 'Oyunlar Bitti!', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 10),
        Center(child: StarRow(stars: o.stars, size: 62)),
        const SizedBox(height: 10),
        if (o.testTotal > 0)
          Text('${o.testScore} / ${o.testTotal}', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 48, fontWeight: FontWeight.w700, color: C.purple)),
        Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.soft)),
        const SizedBox(height: 14),
        Panel(
          child: Column(children: [
            _row('🎮', 'Oyunlarda doğru', '${o.gameScore} / ${o.gameTotal}'),
            _row('⭐', 'Kazandığın yıldız', '+${o.earnedStars}'),
            if (widget.practice) _row('💡', 'Serbest çalışma', 'Puan öğretmene gitmez'),
          ]),
        ),
        if (o.wrong.isNotEmpty) ...[
          const SizedBox(height: 12),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tekrar çalışalım:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final w in o.wrong.toSet().take(12))
                  ActionChip(label: Text(w), avatar: const Icon(Icons.volume_up_rounded, size: 18), onPressed: () => Sound.I.say(w)),
              ]),
            ]),
          ),
        ],
        const SizedBox(height: 18),
        if (saving) const Center(child: Padding(padding: EdgeInsets.all(8), child: Text('Sonucun öğretmenine gönderiliyor...'))),
        Btn3D(color: C.purple, expand: true, onTap: saving ? null : () => Navigator.of(context).pop(o), child: const Text('Bitir')),
      ]),
      Positioned.fill(child: Confetti(stars: o.stars >= 1, duration: const Duration(milliseconds: 3500))),
    ]);
  }

  Widget _row(String e, String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [Pic(e, size: 28), const SizedBox(width: 10), Expanded(child: Text(a)), Text(b, style: const TextStyle(fontWeight: FontWeight.w800))]),
      );
}

/// Çevrilen öğrenme kartı (3B dönüş).
class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.card});
  final LearnCard card;
  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 300), () => Sound.I.say(widget.card.en));
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    return GestureDetector(
      onTap: () {
        Sound.I.sfx(Sfx.flip);
        if (c.value < 0.5) {
          c.forward();
        } else {
          c.reverse();
        }
      },
      child: AnimatedBuilder(
        animation: c,
        builder: (_, _) {
          final a = c.value * pi;
          final front = a < pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(a),
            child: Transform(
              alignment: Alignment.center,
              transform: front ? Matrix4.identity() : (Matrix4.identity()..rotateY(pi)),
              child: Panel(
                color: front ? Colors.white : const Color(0xFFFFF4D6),
                child: SizedBox.expand(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (front) ...[
                      Wrap(alignment: WrapAlignment.center, children: [for (final p in card.pics.take(4)) FloatingPic(p, size: card.pics.length > 1 ? 90 : 150)]),
                      const SizedBox(height: 14),
                      Text(card.en, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 34, fontWeight: FontWeight.w700, color: C.purpleDark)),
                      const SizedBox(height: 10),
                      IconButton.filledTonal(iconSize: 32, onPressed: () => Sound.I.say(card.en), icon: const Icon(Icons.volume_up_rounded)),
                      const SizedBox(height: 6),
                      const Text('Türkçesi için karta dokun', style: TextStyle(color: C.soft)),
                    ] else ...[
                      const Pic('🇹🇷', size: 54),
                      const SizedBox(height: 12),
                      Text(card.tr?.isNotEmpty == true ? card.tr! : '—', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 32, fontWeight: FontWeight.w700, color: C.orange)),
                      const SizedBox(height: 10),
                      Text(card.en, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: C.soft)),
                    ],
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Soru türüne göre doğru oyun görünümünü seçer.
class QuestionView extends StatelessWidget {
  const QuestionView({super.key, required this.q, required this.test, required this.onAnswered, required this.onNext});
  final Question q;
  final bool test;
  final void Function(bool ok) onAnswered;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    switch (q.type) {
      case GameType.spelling:
      case GameType.sentenceOrder:
      case GameType.listenOrder:
        return OrderGame(q: q, onAnswered: onAnswered, onNext: onNext);
      case GameType.matching:
        return MatchingGame(q: q, onAnswered: onAnswered, onNext: onNext);
      case GameType.balloonPop:
        return BalloonGame(q: q, onAnswered: onAnswered, onNext: onNext);
      default:
        return ChoiceGame(q: q, onAnswered: onAnswered, onNext: onNext);
    }
  }
}

/// Çoktan seçmeli oyunların hepsi.
class ChoiceGame extends StatefulWidget {
  const ChoiceGame({super.key, required this.q, required this.onAnswered, required this.onNext});
  final Question q;
  final void Function(bool ok) onAnswered;
  final VoidCallback onNext;
  @override
  State<ChoiceGame> createState() => _ChoiceGameState();
}

class _ChoiceGameState extends State<ChoiceGame> {
  String? picked;

  Question get q => widget.q;

  @override
  void initState() {
    super.initState();
    final autoSpeak = {GameType.listenChoice, GameType.wordToPicture, GameType.meaningEnTr, GameType.sentenceMeaning, GameType.trueFalse};
    if (autoSpeak.contains(q.type) && q.speak != null) {
      Future.delayed(const Duration(milliseconds: 350), () => Sound.I.say(q.speak!));
    }
  }

  void _pick(String c) {
    if (picked != null) return;
    setState(() => picked = c);
    final ok = c == q.answer;
    widget.onAnswered(ok);
    final say = q.sentence?.en ?? q.word?.en;
    Future.delayed(const Duration(milliseconds: 450), () {
      if (say != null && q.type != GameType.trueFalse) Sound.I.say(say);
    });
    Future.delayed(Duration(milliseconds: ok ? 1500 : 2300), () {
      if (mounted) widget.onNext();
    });
  }

  String _label(String c) {
    if (q.type == GameType.trueFalse) return c == 'True' ? 'True  ✔' : 'False  ✘';
    return c;
  }

  @override
  Widget build(BuildContext context) {
    final showWord = q.type == GameType.wordToPicture;
    final hidePrompt = q.type == GameType.listenChoice;
    return LayoutBuilder(builder: (context, bc) {
      final big = bc.maxHeight > 560;
      return Column(children: [
        Expanded(
          flex: 5,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (q.scene != null)
                  PrepSceneView(scene: q.scene!, size: big ? 240 : 190)
                else if (q.promptPics.isNotEmpty)
                  Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
                    for (final p in q.promptPics.take(6)) FloatingPic(p, size: q.promptPics.length == 1 ? (big ? 170 : 130) : (q.promptPics.length > 3 ? 64 : 96), amplitude: 5),
                  ]),
                if (hidePrompt) ...[
                  const SizedBox(height: 8),
                  _SpeakerButton(text: q.speak ?? q.answer, big: true),
                ],
                if (!hidePrompt && q.prompt.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _PromptText(q: q, picked: picked, showWord: showWord),
                ],
                if (!hidePrompt && q.speak != null && q.type != GameType.missingLetter) ...[
                  const SizedBox(height: 4),
                  _SpeakerButton(text: q.speak!),
                ],
              ]),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: _choices(),
          ),
        ),
      ]);
    });
  }

  Widget _choices() {
    final cs = q.choices;
    final pics = q.choicePics;
    final long = cs.any((c) => c.length > 18);
    final cols = pics ? 2 : (long || cs.length <= 3 ? 1 : 2);
    return LayoutBuilder(builder: (context, bc) {
      final rows = (cs.length / cols).ceil();
      final h = (bc.maxHeight - (rows - 1) * 12) / rows;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final c in cs)
          SizedBox(
            width: (bc.maxWidth - (cols - 1) * 12) / cols,
            height: h.clamp(48.0, pics ? 150.0 : 84.0),
            child: _choiceButton(c, pics),
          ),
      ]);
    });
  }

  Widget _choiceButton(String c, bool pics) {
    Color col = C.purple;
    if (q.type == GameType.trueFalse) col = c == 'True' ? C.green : C.pink;
    if (pics) col = Colors.white;
    if (picked != null) {
      if (c == q.answer) {
        col = C.green;
      } else if (c == picked) {
        col = C.pink;
      } else {
        col = pics ? const Color(0xFFEDEAF7) : const Color(0xFFBDB8D6);
      }
    }
    return Btn3D(
      onTap: picked == null ? () => _pick(c) : () {},
      color: col,
      sound: picked == null,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: pics
          ? LayoutBuilder(builder: (_, bc) => Pic(c, size: min(bc.maxHeight, 110.0).clamp(36.0, 110.0)))
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_label(c), textAlign: TextAlign.center, style: TextStyle(fontSize: c.length > 30 ? 17 : 22)),
            ),
    );
  }
}

class _PromptText extends StatelessWidget {
  const _PromptText({required this.q, required this.picked, required this.showWord});
  final Question q;
  final String? picked;
  final bool showWord;

  @override
  Widget build(BuildContext context) {
    var text = q.prompt;
    if (picked != null && text.contains('____')) {
      text = text.replaceFirst('____', q.answer);
    } else if (picked != null && q.type == GameType.missingLetter) {
      text = q.word?.en.toLowerCase() ?? text;
    }
    final isTr = q.type == GameType.meaningTrEn || q.type == GameType.correctSentence || q.type == GameType.sentenceOrder;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 5))]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (isTr) const Text('Türkçesi', style: TextStyle(fontSize: 13, color: C.soft)),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            fontSize: q.type == GameType.missingLetter ? 46 : (text.length > 30 ? 24 : 30),
            letterSpacing: q.type == GameType.missingLetter ? 6 : 0,
            color: isTr ? C.orange : C.ink,
          ),
        ),
      ]),
    );
  }
}

class _SpeakerButton extends StatelessWidget {
  const _SpeakerButton({required this.text, this.big = false});
  final String text;
  final bool big;
  @override
  Widget build(BuildContext context) {
    if (big) {
      return Btn3D(
        color: C.orange,
        radius: 60,
        padding: const EdgeInsets.all(28),
        onTap: () => Sound.I.say(text),
        sound: false,
        child: const Icon(Icons.volume_up_rounded, size: 64),
      );
    }
    return IconButton.filledTonal(iconSize: 28, onPressed: () => Sound.I.say(text), icon: const Icon(Icons.volume_up_rounded));
  }
}

/// Harf veya kelime sıralama oyunu.
class OrderGame extends StatefulWidget {
  const OrderGame({super.key, required this.q, required this.onAnswered, required this.onNext});
  final Question q;
  final void Function(bool ok) onAnswered;
  final VoidCallback onNext;
  @override
  State<OrderGame> createState() => _OrderGameState();
}

class _OrderGameState extends State<OrderGame> {
  late final List<String> pool = [...widget.q.tokens];
  late final List<bool> used = List.filled(pool.length, false);
  final placed = <int>[];
  bool? result;

  Question get q => widget.q;
  bool get letters => q.type == GameType.spelling;

  @override
  void initState() {
    super.initState();
    if (q.type == GameType.listenOrder || q.type == GameType.spelling) {
      Future.delayed(const Duration(milliseconds: 350), () => Sound.I.say(q.speak ?? q.answer));
    }
  }

  String get built => placed.map((i) => pool[i]).join(letters ? '' : ' ');

  void _tap(int i) {
    if (result != null || used[i]) return;
    Sound.I.sfx(Sfx.tap);
    setState(() {
      used[i] = true;
      placed.add(i);
    });
    if (placed.length == pool.length) _check();
  }

  void _untap(int k) {
    if (result != null) return;
    setState(() {
      used[placed[k]] = false;
      placed.removeAt(k);
    });
  }

  String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  void _check() {
    final ok = _norm(built) == _norm(q.answer);
    setState(() => result = ok);
    widget.onAnswered(ok);
    Future.delayed(const Duration(milliseconds: 400), () => Sound.I.say(q.answer));
    Future.delayed(Duration(milliseconds: ok ? 1700 : 2800), () {
      if (mounted) widget.onNext();
    });
  }

  @override
  Widget build(BuildContext context) {
    final listen = q.type == GameType.listenOrder;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        if (q.promptPics.isNotEmpty && !listen)
          Wrap(alignment: WrapAlignment.center, children: [for (final p in q.promptPics.take(5)) FloatingPic(p, size: q.promptPics.length == 1 ? 130 : 80)]),
        if (listen) ...[
          if (q.promptPics.isNotEmpty) Wrap(alignment: WrapAlignment.center, children: [for (final p in q.promptPics.take(4)) Pic(p, size: 64)]),
          const SizedBox(height: 8),
          _SpeakerButton(text: q.answer, big: true),
        ],
        if (q.prompt.isNotEmpty && !listen) ...[
          const SizedBox(height: 6),
          Text(q.prompt, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 24, color: C.orange, fontWeight: FontWeight.w600)),
        ],
        if (letters && q.speak != null) _SpeakerButton(text: q.speak!),
        const SizedBox(height: 14),
        // cevap alanı
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          constraints: const BoxConstraints(minHeight: 78),
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: result == null ? Colors.white : (result! ? const Color(0xFFD9F8E6) : const Color(0xFFFFE0E6)),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: result == null ? const Color(0xFFD9D2F5) : (result! ? C.green : C.pink), width: 3),
          ),
          child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            for (var k = 0; k < placed.length; k++)
              GestureDetector(onTap: () => _untap(k), child: _Tile(text: pool[placed[k]], color: C.purple, letter: letters)),
            if (placed.isEmpty) const Padding(padding: EdgeInsets.all(14), child: Text('Parçalara sırayla dokun', style: TextStyle(color: C.soft))),
          ]),
        ),
        if (result == false) ...[
          const SizedBox(height: 8),
          Text('Doğrusu: ${q.answer}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: C.green)),
        ],
        const SizedBox(height: 18),
        Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 12, children: [
          for (var i = 0; i < pool.length; i++)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: used[i] ? 0.25 : 1,
              child: Btn3D(
                onTap: used[i] ? null : () => _tap(i),
                sound: false,
                color: C.tiles[i % C.tiles.length],
                padding: EdgeInsets.symmetric(horizontal: letters ? 18 : 14, vertical: 12),
                child: Text(pool[i], style: TextStyle(fontSize: letters ? 28 : 21)),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        if (result == null && placed.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() {
              placed.clear();
              for (var i = 0; i < used.length; i++) {
                used[i] = false;
              }
            }),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Baştan', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.text, required this.color, required this.letter});
  final String text;
  final Color color;
  final bool letter;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: letter ? 14 : 12, vertical: 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: TextStyle(color: Colors.white, fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: letter ? 26 : 20)),
      );
}

/// Hafıza kartları: kelimeyi resmiyle eşleştir.
class MatchingGame extends StatefulWidget {
  const MatchingGame({super.key, required this.q, required this.onAnswered, required this.onNext});
  final Question q;
  final void Function(bool ok) onAnswered;
  final VoidCallback onNext;
  @override
  State<MatchingGame> createState() => _MatchingGameState();
}

class _MatchingGameState extends State<MatchingGame> {
  late final List<(int pair, bool isPic, String text)> cards = () {
    final l = <(int, bool, String)>[];
    for (var i = 0; i < widget.q.pairs.length; i++) {
      l.add((i, false, widget.q.pairs[i].$1));
      l.add((i, true, widget.q.pairs[i].$2));
    }
    return l..shuffle();
  }();
  final open = <int>{};
  final matched = <int>{};
  int mistakes = 0;
  bool busy = false;

  void _tap(int i) {
    if (busy || open.contains(i) || matched.contains(i)) return;
    Sound.I.sfx(Sfx.flip);
    final c = cards[i];
    if (!c.$2) Sound.I.say(c.$3);
    setState(() => open.add(i));
    if (open.length == 2) {
      busy = true;
      final a = cards[open.first], b = cards[open.last];
      final ok = a.$1 == b.$1 && a.$2 != b.$2;
      Future.delayed(Duration(milliseconds: ok ? 450 : 900), () {
        if (!mounted) return;
        setState(() {
          if (ok) {
            matched.addAll(open);
            Sound.I.sfx(Sfx.correct);
          } else {
            mistakes++;
          }
          open.clear();
          busy = false;
        });
        if (matched.length == cards.length) {
          widget.onAnswered(mistakes <= widget.q.pairs.length);
          Future.delayed(const Duration(milliseconds: 1400), () {
            if (mounted) widget.onNext();
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(builder: (context, bc) {
        final cols = bc.maxWidth > 560 ? 4 : (cards.length <= 6 ? 3 : 2);
        final rows = (cards.length / cols).ceil();
        final w = (bc.maxWidth - (cols - 1) * 10) / cols;
        final h = min((bc.maxHeight - 30 - (rows - 1) * 10) / rows, w * 1.1);
        return Column(children: [
          Text('Hata: $mistakes', style: const TextStyle(fontWeight: FontWeight.w800, color: C.soft)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < cards.length; i++)
              SizedBox(width: w, height: h, child: _MemoryCard(card: cards[i], open: open.contains(i) || matched.contains(i), matched: matched.contains(i), onTap: () => _tap(i))),
          ]),
        ]);
      }),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({required this.card, required this.open, required this.matched, required this.onTap});
  final (int, bool, String) card;
  final bool open, matched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: open ? pi : 0),
        duration: const Duration(milliseconds: 380),
        builder: (_, a, _) {
          final front = a > pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateY(a),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: front ? null : const LinearGradient(colors: [C.purple, C.blue], begin: Alignment.topLeft, end: Alignment.bottomRight),
                color: front ? (matched ? const Color(0xFFD9F8E6) : Colors.white) : null,
                border: Border.all(color: matched ? C.green : Colors.white, width: 3),
                boxShadow: const [BoxShadow(color: Color(0x225B2DB8), blurRadius: 10, offset: Offset(0, 6))],
              ),
              child: Center(
                child: front
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(pi),
                        child: card.$2
                            ? LayoutBuilder(builder: (_, bc) => Pic(card.$3, size: min(bc.maxWidth, bc.maxHeight) * 0.7))
                            : Padding(
                                padding: const EdgeInsets.all(6),
                                child: FittedBox(child: Text(card.$3, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 24, fontWeight: FontWeight.w700, color: C.purpleDark))),
                              ),
                      )
                    : const Text('?', style: TextStyle(fontFamily: 'Fredoka', fontSize: 40, color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Balon patlatma: söylenen kelimenin balonunu bul.
class BalloonGame extends StatefulWidget {
  const BalloonGame({super.key, required this.q, required this.onAnswered, required this.onNext});
  final Question q;
  final void Function(bool ok) onAnswered;
  final VoidCallback onNext;
  @override
  State<BalloonGame> createState() => _BalloonGameState();
}

class _BalloonGameState extends State<BalloonGame> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  final popped = <String>{};
  bool done = false;
  final rnd = Random();
  late final offsets = [for (final _ in widget.q.choices) rnd.nextDouble()];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 350), () => Sound.I.say(widget.q.speak ?? widget.q.answer));
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _tap(String w) {
    if (done || popped.contains(w)) return;
    final ok = w == widget.q.answer;
    Sound.I.sfx(Sfx.pop);
    setState(() {
      popped.add(w);
      done = true;
    });
    widget.onAnswered(ok);
    Future.delayed(const Duration(milliseconds: 400), () => Sound.I.say(widget.q.answer));
    Future.delayed(Duration(milliseconds: ok ? 1400 : 2300), () {
      if (mounted) widget.onNext();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = widget.q.choices;
    return Column(children: [
      const SizedBox(height: 6),
      _SpeakerButton(text: widget.q.speak ?? widget.q.answer),
      Expanded(
        child: LayoutBuilder(builder: (context, bc) {
          final w = bc.maxWidth / cs.length;
          return AnimatedBuilder(
            animation: c,
            builder: (_, _) => Stack(children: [
              for (var i = 0; i < cs.length; i++)
                () {
                  final t = (c.value + offsets[i]) % 1.0;
                  final y = bc.maxHeight * 0.12 + sin(t * 2 * pi) * bc.maxHeight * 0.12 + (i.isEven ? 0 : bc.maxHeight * 0.18);
                  final isPop = popped.contains(cs[i]);
                  final isAns = done && cs[i] == widget.q.answer;
                  return Positioned(
                    left: i * w + 2,
                    top: y,
                    width: w - 4,
                    child: GestureDetector(
                      onTap: () => _tap(cs[i]),
                      child: AnimatedScale(
                        scale: isPop ? 0 : 1,
                        duration: const Duration(milliseconds: 220),
                        child: Column(children: [
                          Stack(alignment: Alignment.center, children: [
                            ColorFiltered(
                              colorFilter: ColorFilter.matrix(hueMatrix(isAns ? 130 : (i * 67.0) % 360)),
                              child: Pic('🎈', size: min(w * 1.15, 130)),
                            ),
                            Positioned(
                              top: min(w * 1.15, 130) * 0.28,
                              child: SizedBox(
                                width: w - 10,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(cs[i], style: const TextStyle(fontFamily: 'Fredoka', fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white, shadows: [Shadow(blurRadius: 4, color: Colors.black45)])),
                                ),
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                  );
                }(),
            ]),
          );
        }),
      ),
    ]);
  }
}

/// Renk tonunu döndürür (saydamlığı korur).
List<double> hueMatrix(double deg) {
  final a = deg * pi / 180, c = cos(a), s = sin(a);
  const lr = 0.213, lg = 0.715, lb = 0.072;
  return [
    lr + c * (1 - lr) + s * (-lr), lg + c * (-lg) + s * (-lg), lb + c * (-lb) + s * (1 - lb), 0, 0,
    lr + c * (-lr) + s * 0.143, lg + c * (1 - lg) + s * 0.140, lb + c * (-lb) + s * (-0.283), 0, 0,
    lr + c * (-lr) + s * (-(1 - lr)), lg + c * (-lg) + s * lg, lb + c * (1 - lb) + s * lb, 0, 0,
    0, 0, 0, 1, 0,
  ];
}
