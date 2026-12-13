import 'package:material_ui/material_ui.dart';

import '../content/bank.dart';
import '../content/models.dart';
import '../data/codes.dart';
import '../data/models.dart';
import '../data/prefs.dart';
import '../data/repo.dart';
import '../games/play.dart';
import '../main.dart';
import '../ui/pic.dart';
import '../ui/sound.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'common.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});
  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  bool _synced = false;

  @override
  void initState() {
    super.initState();
    Sound.I.music('menu');
    final s = Prefs.I.session;
    if (s != null) Repo.I.touch(s.classCode, s.studentCode, avatar: Prefs.I.avatar).catchError((_) {});
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(slide(w));
    Sound.I.music('menu');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = Prefs.I.session;
    return Scaffold(
      body: Bg(
        child: SafeArea(
          child: Narrow(child: s == null ? _noClass() : _withClass(s)),
        ),
      ),
    );
  }

  Widget _noClass() {
    final p = Prefs.I;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
      Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset('assets/brand/logo_512.png', width: 56, height: 56)),
        const SizedBox(width: 12),
        const Expanded(child: AppTitle(size: 30)),
        RoundIcon(icon: Icons.settings_rounded, tooltip: 'Ayarlar', onTap: () => _go(const SettingsScreen())),
      ]),
      const SizedBox(height: 24),
      Center(child: FloatingPic(p.avatar, size: 140)),
      const SizedBox(height: 16),
      SpeechBubble(text: 'Merhaba ${p.name}! Öğretmeninden aldığın sınıf kodu ve öğrenci kodunla sınıfına katıl.'),
      const SizedBox(height: 20),
      Btn3D(
        color: C.orange,
        expand: true,
        onTap: () => _go(const JoinScreen()),
        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Pic('🔑', size: 34),
          SizedBox(width: 10),
          Text('Sınıfa Katıl', style: TextStyle(fontFamily: 'Fredoka', color: Colors.white, fontWeight: FontWeight.w700, fontSize: 26)),
        ]),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: MenuTile(emoji: '❓', label: 'Yardım', color: C.teal, onTap: () => _go(const HelpScreen(teacher: false)))),
        const SizedBox(width: 12),
        Expanded(child: MenuTile(emoji: '⚙️', label: 'Ayarlar', color: C.pink, onTap: () => _go(const SettingsScreen()))),
      ]),
    ]);
  }

  Widget _withClass(StudentSession s) {
    return StreamBuilder<Student?>(
      stream: Repo.I.watchStudent(s.classCode, s.studentCode),
      builder: (context, snap) {
        if (snap.hasError) return _error();
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        final st = snap.data;
        if (st == null) {
          return _gone('Öğretmenin seni bu sınıftan çıkarmış görünüyor. Yeni bir kodla tekrar katılabilirsin.');
        }
        if (st.deviceUid == null || !st.joined) {
          return _gone('Şu an sınıfta değilsin. Tekrar katılmak istersen "Sınıfa Katıl"dan istek gönderebilirsin, öğretmenin onaylayınca kaldığın yerden devam edersin.');
        }
        if (st.deviceUid != Repo.I.uid) {
          return _gone('Bilgilerin başka bir telefona aktarıldı. Bu telefonda devam etmek için tekrar katıl.');
        }
        if (!_synced) {
          _synced = true;
          Repo.I.setBoard(s.classCode, name: st.name, stars: st.stars, avatar: Prefs.I.avatar).catchError((_) {});
        }
        return StreamBuilder<List<Homework>>(
          stream: Repo.I.watchHomework(s.classCode),
          builder: (context, hs) {
            final hws = (hs.data ?? const <Homework>[]).where((h) => h.active).toList();
            final todo = hws.where((h) => !(st.progress[h.id]?.done ?? false)).length;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
              _header(s, st),
              const SizedBox(height: 14),
              SpeechBubble(
                text: todo > 0
                    ? '$todo yeni ödevin var! Hadi başlayalım. 🎮'
                    : (hws.isEmpty ? 'Öğretmenin ödev verince burada göreceksin.' : 'Tüm ödevlerini bitirdin, harikasın! Serbest çalışmayla pratik yapabilirsin.'),
              ),
              const SizedBox(height: 14),
              StreamBuilder<bool>(
                stream: Repo.I.watchLeaderboard(s.classCode),
                builder: (context, lb) {
                  final wide = MediaQuery.of(context).size.width > 600;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: wide ? 3 : 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.05,
                    children: [
                      MenuTile(emoji: '📝', label: 'Ödevlerim', color: C.orange, badge: todo > 0 ? '$todo' : null, onTap: () => _go(HomeworkListScreen(session: s))),
                      MenuTile(emoji: '🎮', label: 'Serbest Çalışma', color: C.green, onTap: () => _practice(s, hws)),
                      MenuTile(emoji: '📖', label: 'Sözlüğüm', color: C.blue, onTap: () => _go(DictionaryScreen(words: wordsOf(hws)))),
                      MenuTile(emoji: '🏅', label: 'Rozetlerim', color: C.purple, onTap: () => _go(BadgesScreen(stars: st.stars))),
                      if (lb.data ?? true) MenuTile(emoji: '🏆', label: 'Sınıf Tablosu', color: C.sun, onTap: () => _go(LeaderboardScreen(classCode: s.classCode))),
                      MenuTile(emoji: '❓', label: 'Yardım', color: C.teal, onTap: () => _go(const HelpScreen(teacher: false))),
                      MenuTile(emoji: '⚙️', label: 'Ayarlar', color: C.pink, onTap: () => _go(const SettingsScreen())),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton.icon(onPressed: () => _leave(s), icon: const Icon(Icons.logout_rounded), label: const Text('Sınıftan çık')),
                TextButton.icon(onPressed: () => _wipe(s), icon: const Icon(Icons.cleaning_services_rounded), label: const Text('Bilgilerimi sil')),
              ]),
            ]);
          },
        );
      },
    );
  }

  Widget _header(StudentSession s, Student st) {
    final streak = Prefs.I.currentStreak;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        GestureDetector(onTap: () => _go(const SettingsScreen()), child: FloatingPic(Prefs.I.avatar, size: 70, amplitude: 4)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(st.name, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 24, fontWeight: FontWeight.w600)),
            Text(s.className, style: const TextStyle(color: C.soft, fontWeight: FontWeight.w700)),
          ]),
        ),
        Column(children: [
          Row(children: [const Pic('⭐', size: 26), Text(' ${st.stars}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18))]),
          const SizedBox(height: 4),
          Row(children: [const Pic('🔥', size: 26), Text(' $streak gün', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]),
        ]),
      ]),
    );
  }

  Widget _error() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SpeechBubble(text: 'İnternete bağlanamadım. Bağlantını kontrol edip tekrar dene.'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => setState(() {}), child: const Text('Tekrar dene')),
        ]),
      );

  Widget _gone(String msg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SpeechBubble(text: msg),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                await Prefs.I.clearStudentLocal();
                if (mounted) setState(() {});
              },
              child: const Text('Tamam'),
            ),
          ]),
        ),
      );

  Future<void> _practice(StudentSession s, List<Homework> hws) async {
    if (hws.isEmpty) return toast(context, 'Serbest çalışma için önce öğretmeninin ödev vermesi gerekiyor.');
    final hw = mergeHomework(hws);
    await _go(LessonScreen(
      hw: hw,
      practice: true,
      onFinish: (o) async {
        final p = Prefs.I;
        p.markStudyToday();
        p.addStat('games', o.gameTotal ~/ (hw.count == 0 ? 5 : hw.count));
        p.addLearned(o.learned);
        final earn = (o.earnedStars / 2).ceil();
        try {
          await Repo.I.addStars(s.classCode, s.studentCode, earn);
          final st = await Repo.I.watchStudent(s.classCode, s.studentCode).first;
          if (st != null) await Repo.I.setBoard(s.classCode, name: st.name, stars: st.stars, avatar: p.avatar);
          await Repo.I.touch(s.classCode, s.studentCode, streak: {'current': p.currentStreak, 'best': p.bestStreak});
        } catch (_) {}
      },
    ));
  }

  Future<void> _leave(StudentSession s) async {
    if (!await confirm(context, 'Sınıftan çıkılsın mı?', 'Bilgilerin öğretmeninde kalır. Aynı kodlarla tekrar katıldığında kaldığın yerden devam edersin.', yes: 'Çık')) return;
    await Repo.I.leaveClass(s.classCode, s.studentCode);
    Prefs.I.lastClassCode = s.classCode;
    Prefs.I.lastStudentCode = s.studentCode;
    await Prefs.I.clearStudentLocal();
    if (mounted) setState(() => _synced = false);
  }

  Future<void> _wipe(StudentSession s) async {
    if (!await confirm(context, 'Bilgilerin bu telefondan silinsin mi?',
        'Bu telefondaki oturumun, sözlüğün ve ayarların silinir. Yıldızların ve ödev sonuçların öğretmeninde saklı kalır, tekrar katıldığında geri gelir.',
        yes: 'Sil', danger: true)) {
      return;
    }
    await Repo.I.leaveClass(s.classCode, s.studentCode);
    await Prefs.I.clearStudentLocal();
    Prefs.I.lastClassCode = '';
    Prefs.I.lastStudentCode = '';
    if (mounted) setState(() => _synced = false);
  }
}

/// Ödevlerdeki tüm içerikten tek bir çalışma ödevi oluşturur.
Homework mergeHomework(List<Homework> hws) {
  final w = <String>{}, p = <String>{}, s = <String>{}, ph = <String>{};
  final c = <CustomItem>[];
  for (final h in hws) {
    w.addAll(h.words);
    p.addAll(h.preps);
    s.addAll(h.structures);
    ph.addAll(h.phrases);
    c.addAll(h.custom);
  }
  return Homework(title: 'Serbest Çalışma', words: w.toList(), preps: p.toList(), structures: s.toList(), phrases: ph.toList(), custom: c, count: 4);
}

/// Ödevlerdeki kelimeler (sözlük için).
List<Word> wordsOf(List<Homework> hws) {
  final bank = ContentBank.I;
  final m = <String, Word>{};
  for (final h in hws) {
    for (final id in h.words) {
      final w = bank.words[id];
      if (w != null) m[w.id] = w;
    }
    for (final c in h.custom) {
      if (c.isSentence) continue;
      final id = 'custom:${c.en.toLowerCase()}';
      m[id] = Word(id: id, en: c.en, tr: c.tr, emoji: c.emoji, pluralRaw: '', flags: const {}, groupId: 'custom', level: 1);
    }
  }
  return m.values.toList();
}

// =================== Ödevlerim ===================
class HomeworkListScreen extends StatelessWidget {
  const HomeworkListScreen({super.key, required this.session});
  final StudentSession session;

  @override
  Widget build(BuildContext context) {
    final s = session;
    return PageShell(
      title: 'Ödevlerim',
      emoji: '📝',
      child: StreamBuilder<Student?>(
        stream: Repo.I.watchStudent(s.classCode, s.studentCode),
        builder: (context, ss) => StreamBuilder<List<Homework>>(
          stream: Repo.I.watchHomework(s.classCode),
          builder: (context, hs) {
            final st = ss.data;
            final l = hs.data;
            if (st == null || l == null) return const Center(child: CircularProgressIndicator());
            final hws = l.where((h) => h.active).toList()
              ..sort((a, b) => (st.progress[a.id]?.done ?? false ? 1 : 0).compareTo(st.progress[b.id]?.done ?? false ? 1 : 0));
            if (hws.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: SpeechBubble(text: 'Şimdilik ödevin yok. Öğretmenin ödev verince burada görünecek.')));
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final h in hws)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _HwCard(hw: h, progress: st.progress[h.id], onTap: () => _play(context, h, st)),
                ),
            ]);
          },
        ),
      ),
    );
  }

  Future<void> _play(BuildContext context, Homework h, Student st) async {
    final s = session;
    await Navigator.of(context).push(slide(LessonScreen(
      hw: h,
      onFinish: (o) async {
        final p = Prefs.I;
        p.markStudyToday();
        p.addStat('done');
        if (o.testScore == o.testTotal && o.testTotal > 0) p.addStat('perfect');
        p.addStat('games', o.gameTotal ~/ (h.count == 0 ? 5 : h.count));
        p.addLearned(o.learned);
        await Repo.I.saveLessonResult(
          classCode: s.classCode,
          studentCode: s.studentCode,
          studentName: st.name,
          hw: h,
          score: o.testScore,
          total: o.testTotal,
          stars: o.stars,
          gameScore: o.gameScore,
          gameTotal: o.gameTotal,
          wrong: o.wrong,
          prev: st.progress[h.id],
          earnedStars: o.earnedStars,
        );
        try {
          await Repo.I.setBoard(s.classCode, name: st.name, stars: st.stars + o.earnedStars, avatar: p.avatar);
          await Repo.I.touch(s.classCode, s.studentCode, streak: {'current': p.currentStreak, 'best': p.bestStreak});
        } catch (_) {}
      },
    )));
    Sound.I.music('menu');
  }
}

class _HwCard extends StatelessWidget {
  const _HwCard({required this.hw, required this.progress, required this.onTap});
  final Homework hw;
  final HwProgress? progress;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final done = progress?.done ?? false;
    final late = hw.due != null && !done && DateTime.now().isAfter(hw.due!);
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      color: done ? const Color(0xFFEFFAEA) : Colors.white,
      child: Row(children: [
        done ? const Pic('🏆', size: 54) : const FloatingPic('🎁', size: 54, amplitude: 3),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hw.title, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            if (done)
              Row(children: [StarRow(stars: progress!.stars, size: 22), Text('  En iyi: ${progress!.best}/10', style: const TextStyle(fontWeight: FontWeight.w700))])
            else
              Text(
                hw.due == null ? 'Yeni! Oyunlar ve 10 soruluk test' : (late ? 'Son gün geçti, yine de yapabilirsin' : 'Son gün: ${hw.due!.day}.${hw.due!.month}'),
                style: TextStyle(color: late ? C.orange : C.soft, fontWeight: FontWeight.w700),
              ),
          ]),
        ),
        Btn3D(
          color: done ? C.blue : C.green,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          onTap: onTap,
          child: Text(done ? 'Tekrar' : 'Başla', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      ]),
    );
  }
}

// =================== Sınıfa katıl ===================
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});
  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final classCode = TextEditingController(text: Prefs.I.lastClassCode);
  final studentCode = TextEditingController(text: Prefs.I.lastStudentCode);
  final name = TextEditingController(text: Prefs.I.name);
  ClassInfo? info;
  bool busy = false;
  String? requestId;
  bool restore = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final pr = Prefs.I.pendingRequest;
    if (pr.isNotEmpty && Prefs.I.lastClassCode.isNotEmpty) {
      requestId = pr;
      _findClass();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Sınıfa Katıl',
      emoji: '🔑',
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (requestId != null && info != null) _waiting() else if (info == null) _step1() else _step2(),
        if (error != null) ...[
          const SizedBox(height: 12),
          Panel(color: const Color(0xFFFFE3DE), child: Row(children: [const Pic('😮', size: 34), const SizedBox(width: 10), Expanded(child: Text(error!, style: const TextStyle(fontWeight: FontWeight.w700)))])),
        ],
      ]),
    );
  }

  Widget _step1() => Column(children: [
        const FloatingPic('🏫', size: 110),
        const SpeechBubble(text: 'Öğretmeninin verdiği 10 haneli sınıf kodunu yaz. Büyük ve küçük harflere dikkat et!'),
        const SizedBox(height: 14),
        TextField(
          controller: classCode,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 10,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: 'Fredoka', fontSize: 28, letterSpacing: 3, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(labelText: 'Sınıf kodu', counterText: ''),
          onSubmitted: (_) => _findClass(),
        ),
        const SizedBox(height: 14),
        Btn3D(
          color: C.orange,
          expand: true,
          onTap: busy ? null : _findClass,
          child: Text(busy ? 'Aranıyor...' : 'Devam', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
        ),
      ]);

  Widget _step2() => Column(children: [
        Panel(
          child: Row(children: [
            const Pic('🏫', size: 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(info!.name, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 22, fontWeight: FontWeight.w600)),
                Text('Öğretmen: ${info!.teacherName}', style: const TextStyle(color: C.soft, fontWeight: FontWeight.w700)),
              ]),
            ),
            TextButton(onPressed: () => setState(() => info = null), child: const Text('Değiştir')),
          ]),
        ),
        const SizedBox(height: 14),
        const SpeechBubble(text: 'Şimdi adını ve öğretmeninin sana verdiği öğrenci kodunu yaz.'),
        const SizedBox(height: 10),
        TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Adın', prefixIcon: Icon(Icons.person_rounded))),
        const SizedBox(height: 10),
        TextField(
          controller: studentCode,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 12,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Öğrenci kodun', prefixIcon: Icon(Icons.badge_rounded), counterText: ''),
          onSubmitted: (_) => _join(),
        ),
        const SizedBox(height: 14),
        Btn3D(
          color: C.green,
          expand: true,
          onTap: busy ? null : _join,
          child: Text(busy ? 'Katılıyor...' : 'Sınıfa Katıl', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
        ),
      ]);

  Widget _waiting() => StreamBuilder<String?>(
        stream: Repo.I.watchRequestStatus(info!.code, requestId!),
        builder: (context, snap) {
          final st = snap.data;
          if (st == 'approved') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!busy) _join(afterApproval: true);
            });
          }
          return Column(children: [
            FloatingPic(st == 'denied' ? '😕' : '📨', size: 120),
            SpeechBubble(
              text: st == 'denied'
                  ? 'Öğretmenin isteğini onaylamadı. Öğretmeninle konuşabilirsin.'
                  : (st == 'approved'
                      ? 'Öğretmenin onayladı! Sınıfa giriyorsun...'
                      : (restore
                          ? 'Bilgilerin başka bir telefonda kayıtlı. Öğretmenine istek gönderdim, onaylayınca bilgilerin bu telefona yüklenecek.'
                          : 'Harika! İsteğin ${info!.teacherName} öğretmenine gitti. Öğretmenin onaylayınca sınıfa gireceksin. Bu ekranda bekleyebilir ya da sonra tekrar bakabilirsin.')),
            ),
            const SizedBox(height: 12),
            if (st == 'pending' || st == null) const CircularProgressIndicator(),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                Prefs.I.pendingRequest = '';
                setState(() => requestId = null);
              },
              child: Text(st == 'denied' ? 'Tamam' : 'Vazgeç'),
            ),
          ]);
        },
      );

  Future<void> _findClass() async {
    final c = classCode.text.trim();
    if (!isValidClassCode(c)) return setState(() => error = 'Sınıf kodu 10 haneli olmalı. Harfleri ve rakamları kontrol et.');
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final i = await Repo.I.getClass(c);
      setState(() {
        info = i;
        if (i == null) error = 'Bu kodla bir sınıf bulamadım. Büyük ve küçük harfleri kontrol et.';
      });
    } catch (_) {
      setState(() => error = 'İnternete bağlanamadım. Bağlantını kontrol et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _join({bool afterApproval = false}) async {
    final i = info;
    if (i == null) return;
    final n = name.text.trim();
    final sc = normStudentCode(studentCode.text);
    if (n.length < 2) return setState(() => error = 'Adını yaz.');
    if (!isValidStudentCode(sc)) return setState(() => error = 'Öğrenci kodunu kontrol et. Öğretmeninin verdiği gibi yaz.');
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final (r, st) = await Repo.I.join(i.code, sc, n);
      if (!mounted) return;
      switch (r) {
        case JoinResult.ok:
          final p = Prefs.I;
          p.session = StudentSession(classCode: i.code, studentCode: sc, name: st?.name ?? n, className: i.name);
          p.lastClassCode = i.code;
          p.lastStudentCode = sc;
          p.pendingRequest = '';
          if (st != null) p.name = st.name;
          Sound.I.sfx(Sfx.win);
          toast(context, afterApproval ? 'Bilgilerin yüklendi, kaldığın yerden devam!' : 'Hoş geldin ${st?.name ?? n}! 🎉');
          appTick.value++;
          Navigator.of(context).pop();
        case JoinResult.noClass:
          setState(() => error = 'Sınıf bulunamadı.');
        case JoinResult.noStudent:
          setState(() => error = 'Bu öğrenci kodu bu sınıfta yok. Kodu öğretmenine sor.');
        case JoinResult.wrongName:
          setState(() => error = 'Adın, öğretmeninin yazdığıyla aynı olmalı. Öğretmenin seni "${st?.name ?? ''}" olarak eklemiş olabilir.');
        case JoinResult.badCode:
          setState(() => error = 'Öğrenci kodunu kontrol et.');
        case JoinResult.needsApproval:
          if (afterApproval) {
            setState(() => error = 'Onay henüz ulaşmadı, birazdan tekrar dene.');
            break;
          }
          final isRestore = st?.deviceUid != null && st?.deviceUid != Repo.I.uid;
          final p = Prefs.I;
          var id = p.pendingRequest;
          if (id.isEmpty || p.lastClassCode != i.code || p.lastStudentCode != sc) {
            id = await Repo.I.sendDataRequest(i.code, sc, st?.name ?? n, kind: isRestore ? 'restore' : 'join');
          }
          p.pendingRequest = id;
          p.lastClassCode = i.code;
          p.lastStudentCode = sc;
          if (mounted) {
            setState(() {
              restore = isRestore;
              requestId = id;
            });
          }
      }
    } catch (_) {
      if (mounted) setState(() => error = 'İnternete bağlanamadım. Bağlantını kontrol et.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
