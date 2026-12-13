import 'package:material_ui/material_ui.dart';

import '../content/bank.dart';
import '../content/models.dart';
import '../content/structures.dart';
import '../data/prefs.dart';
import '../data/repo.dart';
import '../main.dart';
import '../ui/pic.dart';
import '../ui/sound.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'welcome.dart';

Route<T> slide<T>(Widget w) => PageRouteBuilder<T>(
      pageBuilder: (_, _, _) => w,
      transitionsBuilder: (_, a, _, child) => SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).chain(CurveTween(curve: Curves.easeOutCubic)).animate(a),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 320),
    );

class PageShell extends StatelessWidget {
  const PageShell({super.key, required this.title, required this.child, this.emoji, this.actions = const [], this.fab});
  final String title;
  final String? emoji;
  final Widget child;
  final List<Widget> actions;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: fab,
      body: Bg(
        child: SafeArea(
          child: Column(children: [
            TopBar(title: title, emoji: emoji, actions: actions),
            Expanded(child: Narrow(child: child)),
          ]),
        ),
      ),
    );
  }
}

// ---------------- Ayarlar ----------------
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final p = Prefs.I;

  @override
  Widget build(BuildContext context) {
    final student = p.role == 'student';
    return PageShell(
      title: 'Ayarlar',
      emoji: '⚙️',
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          child: Column(children: [
            ListTile(
              leading: Pic(student ? p.avatar : '🧑‍🏫', size: 44),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              subtitle: Text(student ? 'Öğrenci' : 'Öğretmen'),
              trailing: const Icon(Icons.edit_rounded),
              onTap: _editName,
            ),
            if (student)
              ListTile(
                leading: const Pic('🎭', size: 36),
                title: const Text('Karakterimi değiştir'),
                onTap: _pickAvatar,
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(children: [
            SwitchListTile(
              secondary: const Pic('🎵', size: 36),
              title: const Text('Müzik'),
              value: p.music,
              onChanged: (v) {
                setState(() => p.music = v);
                Sound.I.refreshMusic(v ? 'menu' : null);
              },
            ),
            SwitchListTile(
              secondary: const Pic('🔔', size: 36),
              title: const Text('Ses efektleri'),
              value: p.sound,
              onChanged: (v) => setState(() => p.sound = v),
            ),
            ListTile(
              leading: const Pic('🗣️', size: 36),
              title: const Text('Okuma hızı'),
              subtitle: Slider(
                value: p.speechRate,
                min: 0.2,
                max: 0.7,
                divisions: 5,
                label: p.speechRate < 0.35 ? 'Yavaş' : (p.speechRate > 0.5 ? 'Hızlı' : 'Normal'),
                onChanged: (v) => setState(() => p.speechRate = v),
                onChangeEnd: (_) => Sound.I.say('Hello! How are you today?'),
              ),
            ),
            ListTile(
              leading: const Pic('🔠', size: 36),
              title: const Text('Yazı büyüklüğü'),
              subtitle: Slider(
                value: p.textScale,
                min: 0.85,
                max: 1.3,
                divisions: 3,
                onChanged: (v) => setState(() => p.textScale = v),
                onChangeEnd: (_) => appTick.value++,
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(children: [
            ListTile(
              leading: const Pic('🔁', size: 36),
              title: const Text('Rolümü değiştir'),
              subtitle: Text(student ? 'Öğretmen olarak devam et' : 'Öğrenci olarak devam et'),
              onTap: () async {
                if (await confirm(context, 'Rol değişsin mi?', 'Hoş geldin ekranına döneceksin. Sınıf bilgilerin silinmez.')) {
                  if (context.mounted) restartWelcome(context);
                }
              },
            ),
            ListTile(
              leading: const Pic('ℹ️', size: 36),
              title: const Text('Hakkında'),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'English Class',
                applicationVersion: '1.0.0',
                applicationIcon: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset('assets/brand/logo_512.png', width: 56)),
                children: const [
                  Text('Çocuklar için öğretmen destekli İngilizce oyunları.\n\n3B resimler: Microsoft Fluent Emoji (MIT lisansı).\nYazı tipleri: Fredoka ve Nunito (SIL Open Font License).\nMüzikler ve sesler uygulama için özel olarak bestelenmiştir.'),
                ],
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Future<void> _editName() async {
    final c = TextEditingController(text: p.name);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adın'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    if (r != null && r.length >= 2) setState(() => p.name = r);
  }

  Future<void> _pickAvatar() async {
    var sel = p.avatar;
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: AvatarGrid(
            selected: sel,
            onPick: (a) {
              set(() => sel = a);
              setState(() => p.avatar = a);
              final s = p.session;
              if (s != null) Repo.I.touch(s.classCode, s.studentCode, avatar: a).catchError((_) {});
            },
          ),
        ),
      ),
    );
  }
}

// ---------------- Yardım ----------------
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, required this.teacher});
  final bool teacher;

  @override
  Widget build(BuildContext context) {
    final items = teacher
        ? const [
            ('🏫', 'Sınıf nasıl kurulur?', 'Ana menüde "Yeni Sınıf Kur"a dokun. Sınıf adını ve yedeklerin gideceği e-postayı yaz. Uygulama 10 haneli bir sınıf kodu oluşturur.'),
            ('🧒', 'Öğrenci nasıl eklenir?', 'Sınıfına gir, "Öğrenciler" sekmesinde "Öğrenci Ekle"ye dokun. Birden fazla ismi alt alta yazabilirsin. Kod yazmazsan her öğrenciye 6 haneli bir kod verilir.'),
            ('🔑', 'Öğrenci nasıl katılır?', 'Öğrenciye sınıf kodunu ve kendi öğrenci kodunu ver. Öğrenci adını senin yazdığın gibi yazar ve iki kodu girer. Sonra "İstekler" sekmesinde "Onayla"ya dokunana kadar bekler. Onayın olmadan kimse sınıfa giremez.'),
            ('🔢', 'Öğrenci kodunu ben belirleyebilir miyim?', 'Evet. Öğrenci eklerken isimden sonra | ve kodu yaz (ör. Ali Yılmaz | ALI2025). Sonradan öğrencinin menüsünden "Kodunu değiştir" de diyebilirsin. Kod 4-12 harf ya da rakamdır.'),
            ('📝', 'Ödev nasıl verilir?', '"Ödevler" sekmesinde "Ödev Ver"e dokun. Kelimeleri, edatları, cümle yapılarını ve hazır cümleleri seç ya da kendi içeriğini ekle. Uygulama bunlardan oyunları ve 10 soruluk testi kendisi hazırlar.'),
            ('📊', 'Sonuçları nerede görürüm?', '"Rapor" sekmesinde her öğrencinin test puanını, yıldızlarını ve en çok yanlış yapılan kelimeleri görürsün.'),
            ('📨', 'Öğrenci uygulamayı silerse?', 'Bilgiler sende saklıdır. Öğrenci tekrar katılırken "Bilgilerimi Yükle" isteği gönderir, sen "İstekler" sekmesinden "Bilgileri Gönder"e dokunursun.'),
            ('💾', 'Yedek nasıl alınır?', '"Sınıf" sekmesinde "Yedeği E-postaya Gönder"e dokun. Telefonun değişirse ana menüdeki "Yedekten Yükle" ile sınıfını geri getirirsin.'),
          ]
        : const [
            ('🔑', 'Sınıfa nasıl katılırım?', 'Öğretmeninden sınıf kodunu ve öğrenci kodunu al. "Sınıfa Katıl"a dokun, kodları yaz. Öğretmenin onaylayınca sınıfa girersin.'),
            ('🎮', 'Ödevler nasıl çalışır?', 'Her ödevde önce kartlarla öğrenirsin, sonra oyunlar oynarsın, en sonunda 10 soruluk test çözersin. Test sonucun öğretmenine gider.'),
            ('⭐', 'Yıldızlar ne işe yarar?', 'Oyunlarda ve testte yıldız kazanırsın. Yıldızlarla rozetler açılır ve sınıf tablosunda yükselirsin.'),
            ('📖', 'Sözlüğüm nedir?', 'Ödevlerindeki tüm kelimeler resmi, sesi ve Türkçesiyle burada durur.'),
            ('🔄', 'Uygulamayı silersem?', 'Bilgilerin öğretmeninde saklı. Tekrar katılırken "Bilgilerimi Yükle" isteği gönder, öğretmenin onaylayınca kaldığın yerden devam edersin.'),
          ];
    return PageShell(
      title: 'Yardım',
      emoji: '❓',
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const SpeechBubble(text: 'Merak ettiğin her şey burada!'),
        const SizedBox(height: 10),
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: ExpansionTile(
                shape: const Border(),
                leading: Pic(it.$1, size: 36),
                title: Text(it.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
                children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Text(it.$3))],
              ),
            ),
          ),
      ]),
    );
  }
}

// ---------------- Rozetler ----------------
class BadgeDef {
  const BadgeDef(this.emoji, this.title, this.desc, this.target, this.value);
  final String emoji, title, desc;
  final int target;
  final int Function(BadgeStats s) value;
}

class BadgeStats {
  BadgeStats({required this.stars, required this.done, required this.perfect, required this.streak, required this.games, required this.words});
  final int stars, done, perfect, streak, games, words;
}

final badgeDefs = <BadgeDef>[
  BadgeDef('🌱', 'İlk Adım', 'İlk ödevini bitir', 1, (s) => s.done),
  BadgeDef('⭐', 'Yıldız Toplayıcı', '50 yıldız topla', 50, (s) => s.stars),
  BadgeDef('🌟', 'Parlayan Yıldız', '200 yıldız topla', 200, (s) => s.stars),
  BadgeDef('💫', 'Yıldız Ustası', '500 yıldız topla', 500, (s) => s.stars),
  BadgeDef('📚', 'Çalışkan', '5 ödev bitir', 5, (s) => s.done),
  BadgeDef('🎓', 'Ödev Şampiyonu', '20 ödev bitir', 20, (s) => s.done),
  BadgeDef('💯', 'Tam Puan', 'Bir testten 10/10 al', 1, (s) => s.perfect),
  BadgeDef('🏆', 'Kusursuz', '5 testten 10/10 al', 5, (s) => s.perfect),
  BadgeDef('🔥', 'Seri Başladı', '3 gün üst üste çalış', 3, (s) => s.streak),
  BadgeDef('🚀', 'Durdurulamaz', '7 gün üst üste çalış', 7, (s) => s.streak),
  BadgeDef('🎮', 'Oyun Sever', '25 oyun oyna', 25, (s) => s.games),
  BadgeDef('🕹️', 'Oyun Kurdu', '100 oyun oyna', 100, (s) => s.games),
  BadgeDef('🔤', 'Kelime Avcısı', '50 kelime öğren', 50, (s) => s.words),
  BadgeDef('🧠', 'Kelime Dehası', '200 kelime öğren', 200, (s) => s.words),
];

BadgeStats localStats(int stars) {
  final p = Prefs.I;
  return BadgeStats(stars: stars, done: p.stat('done'), perfect: p.stat('perfect'), streak: p.bestStreak, games: p.stat('games'), words: p.learned.length);
}

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key, required this.stars});
  final int stars;
  @override
  Widget build(BuildContext context) {
    final s = localStats(stars);
    final got = badgeDefs.where((b) => b.value(s) >= b.target).length;
    return PageShell(
      title: 'Rozetlerim',
      emoji: '🏅',
      child: ListView(padding: const EdgeInsets.all(16), children: [
        SpeechBubble(text: '$got / ${badgeDefs.length} rozet kazandın!'),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.82,
          children: [
            for (final b in badgeDefs)
              () {
                final v = b.value(s);
                final ok = v >= b.target;
                return Panel(
                  padding: const EdgeInsets.all(12),
                  color: ok ? const Color(0xFFFFF4D6) : Colors.white,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Opacity(opacity: ok ? 1 : 0.3, child: ok ? FloatingPic(b.emoji, size: 70, amplitude: 4) : Pic(b.emoji, size: 70)),
                    const SizedBox(height: 6),
                    Text(b.title, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 18, fontWeight: FontWeight.w600)),
                    Text(b.desc, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: C.soft)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: (v / b.target).clamp(0, 1).toDouble(), minHeight: 8, backgroundColor: const Color(0xFFEDEAF7), valueColor: AlwaysStoppedAnimation(ok ? C.green : C.orange)),
                    ),
                  ]),
                );
              }(),
          ],
        ),
      ]),
    );
  }
}

// ---------------- Sözlük ----------------
class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key, required this.words, this.title = 'Sözlüğüm'});
  final List<Word> words;
  final String title;
  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final learned = Prefs.I.learned.toSet();
    final l = widget.words.where((w) => q.isEmpty || w.en.toLowerCase().contains(q) || w.tr.toLowerCase().contains(q)).toList()
      ..sort((a, b) => a.en.toLowerCase().compareTo(b.en.toLowerCase()));
    return PageShell(
      title: widget.title,
      emoji: '📖',
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), labelText: 'Kelime ara'),
            onChanged: (v) => setState(() => q = v.toLowerCase().trim()),
          ),
        ),
        Expanded(
          child: l.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: SpeechBubble(text: 'Ödevlerindeki kelimeler burada görünecek.')))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.9),
                  itemCount: l.length,
                  itemBuilder: (_, i) {
                    final w = l[i];
                    return Panel(
                      padding: const EdgeInsets.all(8),
                      onTap: () => Sound.I.say(w.en),
                      child: Stack(children: [
                        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Pic(w.emoji, size: 62),
                          const SizedBox(height: 4),
                          FittedBox(child: Text(w.en, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 20, fontWeight: FontWeight.w600, color: C.purpleDark))),
                          FittedBox(child: Text(w.tr, style: const TextStyle(color: C.orange, fontWeight: FontWeight.w800))),
                        ]),
                        if (learned.contains(w.id)) const Positioned(right: 0, top: 0, child: Pic('✅', size: 20)),
                        const Positioned(left: 0, top: 0, child: Icon(Icons.volume_up_rounded, size: 18, color: C.soft)),
                      ]),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

// ---------------- Sınıf tablosu ----------------
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key, required this.classCode});
  final String classCode;
  @override
  Widget build(BuildContext context) {
    final me = Repo.I.uid;
    return PageShell(
      title: 'Sınıf Tablosu',
      emoji: '🏆',
      child: StreamBuilder<List<BoardEntry>>(
        stream: Repo.I.watchBoard(classCode),
        builder: (context, snap) {
          final l = snap.data;
          if (l == null) return const Center(child: CircularProgressIndicator());
          if (l.isEmpty) return const Center(child: SpeechBubble(text: 'Henüz kimse yıldız toplamadı. İlk sen ol!'));
          return ListView(padding: const EdgeInsets.all(16), children: [
            if (l.isNotEmpty) _podium(l.take(3).toList()),
            const SizedBox(height: 12),
            for (var i = 0; i < l.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  color: l[i].uid == me ? const Color(0xFFFFF4D6) : Colors.white,
                  child: Row(children: [
                    SizedBox(width: 34, child: Text('${i + 1}', style: const TextStyle(fontFamily: 'Fredoka', fontSize: 22, fontWeight: FontWeight.w700, color: C.purple))),
                    Pic(l[i].avatar, size: 40),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l[i].name + (l[i].uid == me ? ' (sen)' : ''), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                    const Pic('⭐', size: 24),
                    const SizedBox(width: 4),
                    Text('${l[i].stars}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }

  Widget _podium(List<BoardEntry> top) {
    Widget col(BoardEntry e, String medal, double h) => Expanded(
          child: Column(children: [
            FloatingPic(e.avatar, size: 60, amplitude: 4),
            Text(e.name.split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Container(
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(16)), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8)]),
              child: Center(child: Pic(medal, size: 40)),
            ),
          ]),
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      if (top.length > 1) col(top[1], '🥈', 70) else const Spacer(),
      col(top[0], '🥇', 100),
      if (top.length > 2) col(top[2], '🥉', 50) else const Spacer(),
    ]);
  }
}

// ---------------- İçerik deposu (öğretmen) ----------------
class ContentBrowser extends StatelessWidget {
  const ContentBrowser({super.key});
  @override
  Widget build(BuildContext context) {
    final b = ContentBank.I;
    return DefaultTabController(
      length: 4,
      child: PageShell(
        title: 'İçerik Deposu',
        emoji: '📚',
        child: Column(children: [
          Text('${b.wordCount} kelime • ${b.verbs.length} fiil • ${structures.length} cümle yapısı • ${b.phraseCount} hazır cümle',
              style: const TextStyle(fontWeight: FontWeight.w800, color: C.soft)),
          const TabBar(isScrollable: true, tabs: [Tab(text: 'Kelimeler'), Tab(text: 'Cümle Yapıları'), Tab(text: 'Edatlar'), Tab(text: 'Hazır Cümleler')]),
          Expanded(
            child: TabBarView(children: [
              ListView(padding: const EdgeInsets.all(12), children: [
                for (final g in b.groups)
                  Card(
                    child: ListTile(
                      leading: Pic(g.emoji, size: 40),
                      title: Text(g.tr, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${g.words.length} kelime • Seviye ${g.level}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(slide(DictionaryScreen(words: g.words, title: g.tr))),
                    ),
                  ),
              ]),
              ListView(padding: const EdgeInsets.all(12), children: [
                for (final s in structures)
                  Card(
                    child: ListTile(
                      leading: Pic(s.emoji, size: 36),
                      title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${s.desc}\nÖrnek: ${s.example}'),
                      isThreeLine: true,
                      onTap: () => Sound.I.say(s.example),
                    ),
                  ),
              ]),
              ListView(padding: const EdgeInsets.all(12), children: [
                const Text('Yer edatları', style: TextStyle(fontFamily: 'Fredoka', fontSize: 20)),
                for (final p in b.placePreps) ListTile(leading: Pic(p.emoji, size: 32), title: Text(p.en), subtitle: Text(p.tr), onTap: () => Sound.I.say(p.en)),
                const Text('Zaman edatları', style: TextStyle(fontFamily: 'Fredoka', fontSize: 20)),
                for (final t in b.timePreps) ListTile(dense: true, title: Text('${t.prep} ${t.phrase}'), subtitle: Text(t.tr), onTap: () => Sound.I.say('${t.prep} ${t.phrase}')),
                const Text('Hareket edatları', style: TextStyle(fontFamily: 'Fredoka', fontSize: 20)),
                for (final m in b.movePreps) ListTile(leading: Pic(m.emoji, size: 32), title: Text(m.sentence), subtitle: Text(m.sentenceTr), onTap: () => Sound.I.say(m.sentence)),
              ]),
              ListView(padding: const EdgeInsets.all(12), children: [
                for (final g in b.phraseGroups)
                  Card(
                    child: ExpansionTile(
                      leading: Pic(g.emoji, size: 36),
                      title: Text(g.tr, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${g.phrases.length} cümle'),
                      children: [
                        for (final p in g.phrases) ListTile(dense: true, leading: Pic(p.emoji.isEmpty ? g.emoji : p.emoji, size: 26), title: Text(p.en), subtitle: Text(p.tr), onTap: () => Sound.I.say(p.en)),
                      ],
                    ),
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
