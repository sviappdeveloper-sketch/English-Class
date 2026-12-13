import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/backup.dart';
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
import 'homework_editor.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});
  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  @override
  void initState() {
    super.initState();
    Sound.I.music('menu');
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(slide(w));
    Sound.I.music('menu');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = Prefs.I;
    final classes = p.teacherClasses;
    final wide = MediaQuery.of(context).size.width > 600;
    return Scaffold(
      body: Bg(
        child: SafeArea(
          child: Narrow(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset('assets/brand/logo_512.png', width: 56, height: 56)),
                const SizedBox(width: 12),
                const Expanded(child: AppTitle(size: 30)),
                RoundIcon(icon: Icons.settings_rounded, tooltip: 'Ayarlar', onTap: () => _go(const SettingsScreen())),
              ]),
              const SizedBox(height: 14),
              SpeechBubble(text: 'Merhaba ${p.name} Öğretmen! ${classes.isEmpty ? 'Hadi ilk sınıfını kuralım.' : 'Bugün hangi sınıfla çalışıyoruz?'}'),
              const SizedBox(height: 16),
              if (classes.isNotEmpty) ...[
                const Text('Sınıflarım', style: TextStyle(fontFamily: 'Fredoka', fontSize: 24, fontWeight: FontWeight.w600, color: C.purpleDark)),
                const SizedBox(height: 8),
                for (final c in classes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ClassCard(ref: c, onTap: () => _go(ClassScreen(ref: c))),
                  ),
                const SizedBox(height: 8),
              ],
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: wide ? 3 : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.05,
                children: [
                  MenuTile(emoji: '🏫', label: 'Yeni Sınıf Kur', color: C.orange, onTap: _createClass),
                  MenuTile(emoji: '📚', label: 'İçerik Deposu', color: C.purple, onTap: () => _go(const ContentBrowser())),
                  MenuTile(emoji: '🎮', label: 'Oyunları Dene', color: C.green, onTap: _tryGames),
                  MenuTile(emoji: '💾', label: 'Yedekten Yükle', color: C.blue, onTap: _restore),
                  MenuTile(emoji: '❓', label: 'Yardım', color: C.teal, onTap: () => _go(const HelpScreen(teacher: true))),
                  MenuTile(emoji: '⚙️', label: 'Ayarlar', color: C.pink, onTap: () => _go(const SettingsScreen())),
                ],
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _createClass() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final teacher = TextEditingController(text: Prefs.I.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni Sınıf'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Sınıf adı', hintText: 'ör. 3-A İngilizce')),
            const SizedBox(height: 10),
            TextField(controller: teacher, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Öğretmen adı')),
            const SizedBox(height: 10),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Yedek e-posta adresi', helperText: 'Sınıf yedekleri bu adrese gönderilir.')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sınıfı Kur')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final n = name.text.trim();
    final e = email.text.trim();
    if (n.length < 2) return toast(context, 'Sınıf adı en az 2 harf olmalı.');
    if (e.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) return toast(context, 'E-posta adresi geçerli görünmüyor.');
    try {
      final (code, claim) = await Repo.I.createClass(name: n, teacherName: teacher.text.trim().isEmpty ? Prefs.I.name : teacher.text.trim(), backupEmail: e);
      final ref = TeacherClassRef(code, n, claim);
      Prefs.I.addTeacherClass(ref);
      Sound.I.sfx(Sfx.win);
      if (!mounted) return;
      setState(() {});
      await showDialog(context: context, builder: (ctx) => _CodeDialog(title: 'Sınıfın hazır! 🎉', code: code, note: 'Bu kodu öğrencilerine ver. Büyük ve küçük harfler önemlidir.'));
      if (mounted) _go(ClassScreen(ref: ref));
    } catch (err) {
      if (mounted) toast(context, 'Sınıf kurulamadı. İnternet bağlantını kontrol et.');
    }
  }

  Future<void> _restore() async {
    try {
      final n = await Backup.pickAndRestore();
      if (n == null || !mounted) return;
      setState(() {});
      toast(context, '"$n" sınıfı geri yüklendi.');
    } catch (e) {
      if (mounted) toast(context, 'Yedek yüklenemedi: $e');
    }
  }

  void _tryGames() {
    final hw = Homework(
      title: 'Deneme: Hayvanlar ve "in / on / under"',
      words: [for (final w in ['cat', 'dog', 'bird', 'fish', 'rabbit', 'horse', 'cow', 'duck']) w],
      preps: const ['place:in', 'place:on', 'place:under'],
      structures: const ['to_be', 'can'],
      count: 3,
    );
    _go(LessonScreen(hw: hw, practice: true));
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.ref, required this.onTap});
  final TeacherClassRef ref;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        const FloatingPic('🏫', size: 54, amplitude: 3),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ref.name, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 22, fontWeight: FontWeight.w600)),
            StreamBuilder<List<Student>>(
              stream: Repo.I.watchStudents(ref.code),
              builder: (_, s) => Text(s.hasData ? '${s.data!.length} öğrenci • Kod: ${ref.code}' : 'Kod: ${ref.code}', style: const TextStyle(color: C.soft, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        StreamBuilder<List<DataRequest>>(
          stream: Repo.I.watchRequests(ref.code),
          builder: (_, s) {
            final n = (s.data ?? const []).where((r) => r.status == 'pending').length;
            return n == 0 ? const SizedBox() : Badge(label: Text('$n'), child: const Pic('📨', size: 30));
          },
        ),
        const Icon(Icons.chevron_right_rounded, size: 30),
      ]),
    );
  }
}

class _CodeDialog extends StatelessWidget {
  const _CodeDialog({required this.title, required this.code, required this.note});
  final String title, code, note;
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(16)),
          child: SelectableText(code, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 2, color: C.purpleDark)),
        ),
        const SizedBox(height: 10),
        Text(note, textAlign: TextAlign.center),
      ]),
      actions: [
        TextButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            toast(context, 'Kopyalandı');
          },
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Kopyala'),
        ),
        TextButton.icon(
          onPressed: () => SharePlus.instance.share(ShareParams(text: 'English Class sınıf kodu: $code')),
          icon: const Icon(Icons.share_rounded),
          label: const Text('Paylaş'),
        ),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Tamam')),
      ],
    );
  }
}

// =================== Sınıf ekranı ===================
class ClassScreen extends StatelessWidget {
  const ClassScreen({super.key, required this.ref});
  final TeacherClassRef ref;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ClassInfo?>(
      stream: Repo.I.watchClass(ref.code),
      builder: (context, snap) {
        final info = snap.data;
        return DefaultTabController(
          length: 5,
          child: Scaffold(
            body: Bg(
              child: SafeArea(
                child: Column(children: [
                  TopBar(title: info?.name ?? ref.name, emoji: '🏫'),
                  Material(
                    color: Colors.transparent,
                    child: TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.center,
                      labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      tabs: [
                        const Tab(text: 'Öğrenciler', icon: Pic('🧒', size: 26)),
                        const Tab(text: 'Ödevler', icon: Pic('📝', size: 26)),
                        const Tab(text: 'Rapor', icon: Pic('📊', size: 26)),
                        Tab(
                          icon: StreamBuilder<List<DataRequest>>(
                            stream: Repo.I.watchRequests(ref.code),
                            builder: (_, s) {
                              final n = (s.data ?? const []).where((r) => r.status == 'pending').length;
                              return Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Pic('📨', size: 26));
                            },
                          ),
                          text: 'İstekler',
                        ),
                        const Tab(text: 'Sınıf', icon: Pic('🔑', size: 26)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: snap.hasData && info == null
                        ? const Center(child: SpeechBubble(text: 'Bu sınıf bulunamadı. Silinmiş olabilir.'))
                        : TabBarView(children: [
                            _StudentsTab(code: ref.code, className: info?.name ?? ref.name),
                            _HomeworkTab(code: ref.code),
                            _ReportTab(code: ref.code),
                            _RequestsTab(code: ref.code),
                            _ClassTab(ref: ref, info: info),
                          ]),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------- Öğrenciler ----------
class _StudentsTab extends StatelessWidget {
  const _StudentsTab({required this.code, required this.className});
  final String code, className;

  String _invite(Student s) => 'English Class\'a katıl!\nSınıf: $className\nSınıf kodu: $code\nAdın: ${s.name}\nÖğrenci kodun: ${s.code}';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Student>>(
      stream: Repo.I.watchStudents(code),
      builder: (context, snap) {
        final l = snap.data;
        return Narrow(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 90), children: [
            Btn3D(
              color: C.orange,
              expand: true,
              onTap: () => _add(context),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Pic('➕', size: 26),
                SizedBox(width: 8),
                Text('Öğrenci Ekle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
              ]),
            ),
            const SizedBox(height: 12),
            if (l == null) const Center(child: CircularProgressIndicator()),
            if (l != null && l.isEmpty) const SpeechBubble(text: 'Henüz öğrenci yok. İsimleri alt alta yazarak hepsini birden ekleyebilirsin.'),
            if (l != null)
              for (final s in l)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(children: [
                      Pic(s.joined ? '😊' : '🙂', size: 40),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                          Text('Kod: ${s.code} • ${s.joined ? 'Katıldı' : 'Henüz katılmadı'}', style: TextStyle(color: s.joined ? C.green : C.soft, fontWeight: FontWeight.w700, fontSize: 13)),
                        ]),
                      ),
                      const Pic('⭐', size: 22),
                      Text(' ${s.stars}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      PopupMenuButton<String>(
                        onSelected: (v) => _menu(context, v, s),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'share', child: Text('Kodları paylaş')),
                          PopupMenuItem(value: 'copy', child: Text('Öğrenci kodunu kopyala')),
                          PopupMenuItem(value: 'rename', child: Text('Adını değiştir')),
                          PopupMenuItem(value: 'code', child: Text('Kodunu değiştir')),
                          PopupMenuItem(value: 'kick', child: Text('Sınıftan çıkar')),
                          PopupMenuItem(value: 'delete', child: Text('Tamamen sil')),
                        ],
                      ),
                    ]),
                  ),
                ),
            if (l != null && l.isNotEmpty)
              TextButton.icon(
                onPressed: () => SharePlus.instance.share(ShareParams(text: '${[for (final s in l) '${s.name}: ${s.code}'].join('\n')}\n\nSınıf kodu: $code')),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Tüm öğrenci kodlarını paylaş'),
              ),
          ]),
        );
      },
    );
  }

  Future<void> _add(BuildContext context) async {
    final c = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Öğrenci Ekle'),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Her satıra bir isim\nör.\nAli Yılmaz\nZeynep Kaya | ZEYNEP7',
            helperText: 'Kodu kendin belirlemek için isimden sonra | ve kodu yaz (4-12 harf/rakam). Boş bırakırsan kod otomatik oluşur.',
            helperMaxLines: 3,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Ekle')),
        ],
      ),
    );
    if (r == null) return;
    final lines = r.split('\n').map((e) => e.trim()).where((e) => e.length >= 2).toList();
    var n = 0;
    final problems = <String>[];
    for (final line in lines) {
      final parts = line.split(RegExp(r'[|;\t]'));
      final name = parts.first.trim();
      final wanted = parts.length > 1 ? parts[1].trim() : null;
      if (name.length < 2) continue;
      try {
        await Repo.I.addStudent(code, name, wanted: wanted);
        n++;
      } catch (e) {
        final m = '$e';
        problems.add(m.startsWith('taken:') ? '$name: ${m.substring(6)} kodu başka bir öğrencide' : (m.startsWith('bad:') ? '$name: kod 4-12 harf ya da rakam olmalı' : '$name eklenemedi'));
      }
    }
    if (!context.mounted) return;
    if (problems.isEmpty) {
      toast(context, '$n öğrenci eklendi. Her birinin kodu listede.');
    } else {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$n öğrenci eklendi'),
          content: Text('Eklenemeyenler:\n${problems.join('\n')}'),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam'))],
        ),
      );
    }
  }

  Future<void> _menu(BuildContext context, String v, Student s) async {
    switch (v) {
      case 'share':
        await SharePlus.instance.share(ShareParams(text: _invite(s)));
      case 'copy':
        await Clipboard.setData(ClipboardData(text: s.code));
        if (context.mounted) toast(context, 'Kopyalandı');
      case 'rename':
        final c = TextEditingController(text: s.name);
        final r = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Öğrencinin adı'),
            content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.words),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
              FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
            ],
          ),
        );
        if (r != null && r.length >= 2) await Repo.I.renameStudent(code, s.code, r);
      case 'code':
        final c = TextEditingController(text: s.code);
        final r = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('${s.name} için yeni kod'),
            content: TextField(
              controller: c,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              maxLength: 12,
              decoration: const InputDecoration(helperText: '4-12 harf ya da rakam. İlerlemesi ve sonuçları yeni koda taşınır. Öğrenci yeni kodla tekrar katılır.', helperMaxLines: 3),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
              FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Kaydet')),
            ],
          ),
        );
        if (r == null) return;
        try {
          await Repo.I.changeStudentCode(code, s.code, r);
          if (context.mounted) toast(context, 'Yeni kod: ${r.trim().toUpperCase()}');
        } catch (e) {
          if (context.mounted) toast(context, '$e'.startsWith('taken:') ? 'Bu kod başka bir öğrencide.' : 'Kod 4-12 harf ya da rakam olmalı.');
        }
      case 'kick':
        if (await confirm(context, '${s.name} sınıftan çıkarılsın mı?', 'Öğrenci sınıfa giremez ama yıldızları ve sonuçları saklanır. Tekrar katılmak isterse senin onayın gerekir.', yes: 'Çıkar')) {
          await Repo.I.kickStudent(code, s.code);
          if (context.mounted) toast(context, '${s.name} sınıftan çıkarıldı.');
        }
      case 'delete':
        if (await confirm(context, '${s.name} silinsin mi?', 'Öğrencinin tüm ilerlemesi ve yıldızları silinir. Bu geri alınamaz.', yes: 'Sil', danger: true)) {
          await Repo.I.removeStudent(code, s.code);
        }
    }
  }
}

// ---------- Ödevler ----------
class _HomeworkTab extends StatelessWidget {
  const _HomeworkTab({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Homework>>(
      stream: Repo.I.watchHomework(code),
      builder: (context, snap) {
        final l = snap.data;
        return StreamBuilder<List<Student>>(
          stream: Repo.I.watchStudents(code),
          builder: (context, ss) {
            final studs = ss.data ?? const <Student>[];
            return Narrow(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 90), children: [
                Btn3D(
                  color: C.purple,
                  expand: true,
                  onTap: () => Navigator.of(context).push(slide(HomeworkEditor(classCode: code))),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Pic('📝', size: 26),
                    SizedBox(width: 8),
                    Text('Ödev Ver', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                  ]),
                ),
                const SizedBox(height: 12),
                if (l == null) const Center(child: CircularProgressIndicator()),
                if (l != null && l.isEmpty) const SpeechBubble(text: 'Henüz ödev yok. Kelimeleri, edatları ve cümle yapılarını seç, oyunları ben hazırlayayım!'),
                if (l != null)
                  for (final h in l)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                        color: h.active ? Colors.white : const Color(0xFFF1EEF8),
                        child: Row(children: [
                          Pic(h.active ? '📗' : '📕', size: 40),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(h.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                              Text(
                                '${h.itemCount} içerik • ${studs.where((s) => s.progress[h.id]?.done ?? false).length}/${studs.length} öğrenci bitirdi'
                                '${h.due != null ? ' • Son gün: ${h.due!.day}.${h.due!.month}' : ''}',
                                style: const TextStyle(color: C.soft, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ]),
                          ),
                          Switch(value: h.active, onChanged: (v) => Repo.I.setHomeworkActive(code, h.id, v)),
                          PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'edit') {
                                Navigator.of(context).push(slide(HomeworkEditor(classCode: code, initial: h)));
                              } else if (v == 'try') {
                                await Navigator.of(context).push(slide(LessonScreen(hw: h, practice: true)));
                                Sound.I.music('menu');
                              } else if (v == 'delete') {
                                if (await confirm(context, 'Ödev silinsin mi?', '"${h.title}" öğrencilerin listesinden kalkar.', yes: 'Sil', danger: true)) {
                                  await Repo.I.deleteHomework(code, h.id);
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'try', child: Text('Oyna ve dene')),
                              PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                              PopupMenuItem(value: 'delete', child: Text('Sil')),
                            ],
                          ),
                        ]),
                      ),
                    ),
              ]),
            );
          },
        );
      },
    );
  }
}

// ---------- Rapor ----------
class _ReportTab extends StatelessWidget {
  const _ReportTab({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Repo.I.watchResultMaps(code),
      builder: (context, rs) => StreamBuilder<List<Student>>(
        stream: Repo.I.watchStudents(code),
        builder: (context, ss) => StreamBuilder<List<Homework>>(
          stream: Repo.I.watchHomework(code),
          builder: (context, hs) {
            if (!rs.hasData || !ss.hasData || !hs.hasData) return const Center(child: CircularProgressIndicator());
            final results = rs.data!;
            final studs = ss.data!;
            final hws = hs.data!;
            if (results.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(20), child: SpeechBubble(text: 'Öğrenciler ödev bitirdikçe sonuçlar burada görünecek.')));
            }
            double pct(Map m) => ((m['score'] ?? 0) as int) / (((m['total'] ?? 10) as int).clamp(1, 100));
            final avg = results.map(pct).reduce((a, b) => a + b) / results.length;
            final missed = <String, int>{};
            for (final r in results) {
              for (final w in (r['wrong'] ?? const []) as List) {
                missed[w as String] = (missed[w] ?? 0) + 1;
              }
            }
            final top = missed.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
            final byStudent = <String, List<Map<String, dynamic>>>{};
            for (final r in results) {
              byStudent.putIfAbsent(r['studentCode'] as String? ?? '', () => []).add(r);
            }
            return Narrow(
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Row(children: [
                  Expanded(child: _stat('📈', '%${(avg * 100).round()}', 'Test ortalaması')),
                  const SizedBox(width: 10),
                  Expanded(child: _stat('✅', '${results.length}', 'Bitirilen ödev')),
                  const SizedBox(width: 10),
                  Expanded(child: _stat('⭐', '${studs.fold<int>(0, (a, s) => a + s.stars)}', 'Toplam yıldız')),
                ]),
                const SizedBox(height: 14),
                _title('En çok yanlış yapılanlar'),
                Panel(
                  child: top.isEmpty
                      ? const Text('Harika! Henüz yanlış yapılan bir şey yok.')
                      : Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final e in top.take(15))
                            Chip(label: Text('${e.key}  ×${e.value}', style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: const Color(0xFFFFE3DE)),
                        ]),
                ),
                const SizedBox(height: 14),
                _title('Ödevlere göre'),
                for (final h in hws)
                  () {
                    final hr = results.where((r) => r['homeworkId'] == h.id).toList();
                    final done = studs.where((s) => s.progress[h.id]?.done ?? false).length;
                    final a = hr.isEmpty ? 0.0 : hr.map(pct).reduce((x, y) => x + y) / hr.length;
                    return Card(
                      child: ListTile(
                        leading: const Pic('📝', size: 34),
                        title: Text(h.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('$done/${studs.length} öğrenci bitirdi • Ortalama %${(a * 100).round()}'),
                      ),
                    );
                  }(),
                const SizedBox(height: 14),
                _title('Öğrencilere göre'),
                for (final s in studs)
                  () {
                    final sr = byStudent[s.code] ?? const [];
                    final a = sr.isEmpty ? null : sr.map(pct).reduce((x, y) => x + y) / sr.length;
                    return Card(
                      child: ExpansionTile(
                        leading: Pic(s.joined ? '😊' : '🙂', size: 34),
                        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(a == null ? 'Henüz sonuç yok' : '${sr.length} sonuç • Ortalama %${(a * 100).round()} • ⭐ ${s.stars}'),
                        children: [
                          for (final r in sr)
                            ListTile(
                              dense: true,
                              title: Text(r['title'] as String? ?? ''),
                              trailing: Text('${r['score']}/${r['total']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                              subtitle: ((r['wrong'] ?? const []) as List).isEmpty ? null : Text('Yanlışlar: ${((r['wrong']) as List).take(8).join(', ')}'),
                            ),
                        ],
                      ),
                    );
                  }(),
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 22, fontWeight: FontWeight.w600, color: C.purpleDark)),
      );

  Widget _stat(String e, String v, String l) => Panel(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          Pic(e, size: 34),
          Text(v, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 24, fontWeight: FontWeight.w700)),
          Text(l, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: C.soft, fontWeight: FontWeight.w700)),
        ]),
      );
}

// ---------- İstekler ----------
class _RequestsTab extends StatelessWidget {
  const _RequestsTab({required this.code});
  final String code;
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DataRequest>>(
      stream: Repo.I.watchRequests(code),
      builder: (context, snap) {
        final l = snap.data;
        if (l == null) return const Center(child: CircularProgressIndicator());
        if (l.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: SpeechBubble(text: 'Öğrenciler sınıfa katılmak istediğinde ya da yeni telefonda bilgilerini istediğinde onay istekleri burada görünür.'),
            ),
          );
        }
        final sorted = [...l]..sort((a, b) => (a.status == 'pending' ? 0 : 1).compareTo(b.status == 'pending' ? 0 : 1));
        return Narrow(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            for (final r in sorted)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Pic('📨', size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.isRestore
                              ? '${r.name} (${r.studentCode}) bilgilerinin yeni telefonuna yüklenmesini istiyor.'
                              : '${r.name} (${r.studentCode}) sınıfa katılmak istiyor.',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    if (r.status == 'pending')
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(onPressed: () => Repo.I.denyRequest(code, r), child: const Text('Reddet')),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () async {
                            await Repo.I.approveRequest(code, r);
                            if (context.mounted) toast(context, r.isRestore ? '${r.name} için bilgiler gönderildi.' : '${r.name} sınıfa alındı.');
                          },
                          icon: Icon(r.isRestore ? Icons.send_rounded : Icons.check_rounded),
                          label: Text(r.isRestore ? 'Bilgileri Gönder' : 'Onayla'),
                        ),
                      ])
                    else
                      Row(children: [
                        Text(r.status == 'approved' ? (r.isRestore ? '✅ Gönderildi' : '✅ Onaylandı') : '❌ Reddedildi', style: const TextStyle(fontWeight: FontWeight.w800)),
                        const Spacer(),
                        TextButton(onPressed: () => Repo.I.deleteRequest(code, r.id), child: const Text('Listeden kaldır')),
                      ]),
                  ]),
                ),
              ),
          ]),
        );
      },
    );
  }
}

// ---------- Sınıf ----------
class _ClassTab extends StatelessWidget {
  const _ClassTab({required this.ref, required this.info});
  final TeacherClassRef ref;
  final ClassInfo? info;

  @override
  Widget build(BuildContext context) {
    final i = info;
    if (i == null) return const Center(child: CircularProgressIndicator());
    return Narrow(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          child: Column(children: [
            const Text('Sınıf kodu', style: TextStyle(fontWeight: FontWeight.w800, color: C.soft)),
            const SizedBox(height: 6),
            SelectableText(i.code, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 2, color: C.purpleDark)),
            const Text('Büyük ve küçük harfler önemlidir.', style: TextStyle(color: C.soft)),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: i.code));
                  toast(context, 'Kopyalandı');
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Kopyala'),
              ),
              TextButton.icon(
                onPressed: () => SharePlus.instance.share(ShareParams(text: 'English Class\'ta "${i.name}" sınıfına katıl!\nSınıf kodu: ${i.code}')),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Paylaş'),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            ListTile(
              leading: const Pic('🏷️', size: 32),
              title: const Text('Sınıf adı'),
              subtitle: Text(i.name),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () => _edit(context, 'Sınıf adı', i.name, (v) async {
                await Repo.I.updateClass(i.code, {'name': v});
                Prefs.I.addTeacherClass(TeacherClassRef(ref.code, v, ref.claimKey));
              }),
            ),
            ListTile(
              leading: const Pic('📧', size: 32),
              title: const Text('Yedek e-posta'),
              subtitle: Text(i.backupEmail.isEmpty ? 'Belirlenmedi' : i.backupEmail),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () => _edit(context, 'Yedek e-posta', i.backupEmail, (v) => Repo.I.updateClass(i.code, {'backupEmail': v}), email: true),
            ),
            StreamBuilder<bool>(
              stream: Repo.I.watchLeaderboard(i.code),
              builder: (_, s) => SwitchListTile(
                secondary: const Pic('🏆', size: 32),
                title: const Text('Sınıf yıldız tablosu'),
                subtitle: const Text('Öğrenciler sınıftaki sıralamayı görebilir.'),
                value: s.data ?? true,
                onChanged: (v) => Repo.I.updateClass(i.code, {'leaderboard': v}),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Btn3D(
          color: C.blue,
          expand: true,
          onTap: () async {
            if (i.backupEmail.isEmpty) return toast(context, 'Önce yedek e-posta adresini yaz.');
            try {
              final r = await Backup.send(code: i.code, claimKey: ref.claimKey, className: i.name, email: i.backupEmail);
              if (context.mounted) toast(context, r == 'email' ? 'E-posta hazır, göndermek için Gönder\'e dokun.' : 'Yedek dosyası paylaşıma hazır.');
            } catch (e) {
              if (context.mounted) toast(context, 'Yedek alınamadı: $e');
            }
          },
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Pic('💾', size: 26),
            SizedBox(width: 8),
            Flexible(child: Text('Yedeği E-postaya Gönder', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17))),
          ]),
        ),
        const SizedBox(height: 6),
        const Text('Yedek dosyasıyla sınıfını başka bir telefona da taşıyabilirsin. Dosyayı kimseyle paylaşma, sınıfın anahtarı içindedir.', textAlign: TextAlign.center, style: TextStyle(color: C.soft)),
        const SizedBox(height: 20),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          onPressed: () async {
            if (!await confirm(context, 'Sınıf silinsin mi?', 'Tüm öğrenciler, ödevler ve sonuçlar kalıcı olarak silinir. Önce yedek almanı öneririm.', yes: 'Kalıcı olarak sil', danger: true)) return;
            await Repo.I.deleteClass(i.code);
            Prefs.I.removeTeacherClass(i.code);
            if (context.mounted) Navigator.of(context).pop();
          },
          icon: const Icon(Icons.delete_forever_rounded),
          label: const Text('Sınıfı sil'),
        ),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, String title, String value, Future<void> Function(String) save, {bool email = false}) async {
    final c = TextEditingController(text: value);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, keyboardType: email ? TextInputType.emailAddress : TextInputType.text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    if (r == null) return;
    if (email && r.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(r)) {
      if (context.mounted) toast(context, 'E-posta adresi geçerli görünmüyor.');
      return;
    }
    if (!email && r.length < 2) return;
    await save(r);
  }
}

