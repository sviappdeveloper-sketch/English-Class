import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../content/bank.dart';
import '../content/models.dart';
import '../content/structures.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../games/builder.dart';
import '../games/model.dart';
import '../games/play.dart';
import '../ui/pic.dart';
import '../ui/sound.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// "en | tr | emoji" satırlarını okur. Ayraç: | = ; sekme ya da " - ".
List<CustomItem> parseCustom(String text) {
  final out = <CustomItem>[];
  for (var line in const LineSplitter().convert(text)) {
    line = line.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    List<String> parts;
    if (line.contains('|')) {
      parts = line.split('|');
    } else if (line.contains('\t')) {
      parts = line.split('\t');
    } else if (line.contains('=')) {
      parts = line.split('=');
    } else if (line.contains(';')) {
      parts = line.split(';');
    } else if (line.contains(' - ')) {
      parts = line.split(' - ');
    } else {
      parts = [line];
    }
    parts = parts.map((e) => e.trim().replaceAll(RegExp(r'^"|"$'), '')).toList();
    if (parts.first.isEmpty) continue;
    out.add(CustomItem(parts[0], parts.length > 1 ? parts[1] : '', parts.length > 2 ? parts[2] : ''));
  }
  return out;
}

class HomeworkEditor extends StatefulWidget {
  const HomeworkEditor({super.key, required this.classCode, this.initial});
  final String classCode;
  final Homework? initial;
  @override
  State<HomeworkEditor> createState() => _HomeworkEditorState();
}

class _HomeworkEditorState extends State<HomeworkEditor> {
  final bank = ContentBank.I;
  late final title = TextEditingController(text: widget.initial?.title ?? '');
  late final words = <String>{...?widget.initial?.words};
  late final preps = <String>{...?widget.initial?.preps};
  late final structs = <String>{...?widget.initial?.structures};
  late final phrases = <String>{...?widget.initial?.phrases};
  late final custom = <CustomItem>[...?widget.initial?.custom];
  late final games = <String>{...?widget.initial?.games};
  late int count = widget.initial?.count ?? 5;
  late DateTime? due = widget.initial?.due;
  String search = '';
  bool saving = false;

  Homework get hw => Homework(
        id: widget.initial?.id ?? '',
        title: title.text.trim().isEmpty ? _autoTitle() : title.text.trim(),
        words: words.toList(),
        preps: preps.toList(),
        structures: structs.toList(),
        phrases: phrases.toList(),
        custom: custom,
        games: games.toList(),
        count: count,
        due: due,
        createdAt: widget.initial?.createdAt,
        active: widget.initial?.active ?? true,
      );

  String _autoTitle() {
    final parts = <String>[];
    final gs = <String>{for (final id in words) bank.words[id]?.groupId ?? ''}..remove('');
    for (final g in gs.take(2)) {
      final grp = bank.group(g);
      if (grp != null) parts.add(grp.tr);
    }
    for (final s in structs.take(1)) {
      final st = structures.where((e) => e.id == s).firstOrNull;
      if (st != null) parts.add(st.title);
    }
    if (preps.isNotEmpty) parts.add('Edatlar');
    if (custom.isNotEmpty && parts.isEmpty) parts.add('Kendi içeriğim');
    return parts.isEmpty ? 'Yeni ödev' : parts.join(' + ');
  }

  List<GameType> get _available {
    if (hw.itemCount == 0) return const [];
    try {
      return LessonBuilder(bank, hw, seed: 1).availableTypes;
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final avail = _available;
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        body: Bg(
          child: SafeArea(
            child: Column(children: [
              TopBar(
                title: widget.initial == null ? 'Ödev Ver' : 'Ödevi Düzenle',
                emoji: '📝',
                actions: [
                  RoundIcon(icon: Icons.play_arrow_rounded, tooltip: 'Dene', onTap: _preview),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Narrow(
                  child: TextField(
                    controller: title,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: 'Ödev adı', hintText: _autoTitle(), prefixIcon: const Icon(Icons.edit_note_rounded)),
                  ),
                ),
              ),
              const TabBar(isScrollable: true, tabAlignment: TabAlignment.center, labelStyle: TextStyle(fontWeight: FontWeight.w800), tabs: [
                Tab(text: 'Kelimeler'),
                Tab(text: 'Edatlar'),
                Tab(text: 'Cümle Yapıları'),
                Tab(text: 'Hazır Cümleler'),
                Tab(text: 'Kendi İçeriğim'),
                Tab(text: 'Oyunlar ve Ayarlar'),
              ]),
              Expanded(
                child: TabBarView(children: [
                  _wordsTab(),
                  _prepsTab(),
                  _structTab(),
                  _phrasesTab(),
                  _customTab(),
                  _gamesTab(avail),
                ]),
              ),
              _bottomBar(avail),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(List<GameType> avail) {
    final n = hw.itemCount;
    final chosen = games.isEmpty ? avail.length : games.where((g) => avail.any((a) => a.name == g)).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 12)]),
      child: Narrow(
        child: Row(children: [
          Expanded(
            child: Text(
              n == 0 ? 'Henüz içerik seçmedin.' : '${words.length} kelime, ${preps.length} edat, ${structs.length} yapı, ${phrases.length} cümle grubu, ${custom.length} özel içerik\n$chosen oyun + 10 soruluk test',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Btn3D(
            color: C.green,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            onTap: n == 0 || saving ? null : _save,
            child: Text(saving ? 'Kaydediliyor' : 'Ödevi Ver', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
          ),
        ]),
      ),
    );
  }

  Widget _wordChip(Word w) => FilterChip(
        avatar: w.hasEmoji ? Pic(w.emoji, size: 22) : null,
        label: Text('${w.en} • ${w.tr}'),
        selected: words.contains(w.id),
        onSelected: (v) => setState(() => v ? words.add(w.id) : words.remove(w.id)),
      );

  Widget _wordsTab() {
    final q = search.toLowerCase();
    return Narrow(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), labelText: 'Kelime ara (İngilizce ya da Türkçe)', isDense: true),
                onChanged: (v) => setState(() => search = v.trim()),
              ),
            ),
            if (words.isNotEmpty) TextButton(onPressed: () => setState(words.clear), child: Text('Temizle (${words.length})')),
          ]),
        ),
        Expanded(
          child: q.isNotEmpty
              ? ListView(padding: const EdgeInsets.all(12), children: [
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final w in bank.words.values.where((w) => w.en.toLowerCase().contains(q) || w.tr.toLowerCase().contains(q)).take(150)) _wordChip(w),
                  ]),
                ])
              : ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 24), children: [
                  for (final g in bank.groups)
                    () {
                      final sel = g.words.where((w) => words.contains(w.id)).length;
                      return Card(
                        child: ExpansionTile(
                          leading: Pic(g.emoji, size: 36),
                          title: Text(g.tr, style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text('${g.words.length} kelime • Seviye ${g.level}${sel > 0 ? ' • $sel seçili' : ''}'),
                          trailing: Checkbox(
                            tristate: true,
                            value: sel == 0 ? false : (sel == g.words.length ? true : null),
                            onChanged: (_) => setState(() {
                              if (sel == g.words.length) {
                                words.removeAll(g.words.map((w) => w.id));
                              } else {
                                words.addAll(g.words.map((w) => w.id));
                              }
                            }),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: Wrap(spacing: 6, runSpacing: 6, children: [for (final w in g.words) _wordChip(w)]),
                            ),
                          ],
                        ),
                      );
                    }(),
                ]),
        ),
      ]),
    );
  }

  Widget _section(String t, String sub) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(fontFamily: 'Fredoka', fontSize: 21, fontWeight: FontWeight.w600, color: C.purpleDark)),
          Text(sub, style: const TextStyle(color: C.soft)),
        ]),
      );

  Widget _toggle(String id, Widget label, {Widget? avatar}) => FilterChip(
        avatar: avatar,
        label: label,
        selected: preps.contains(id),
        onSelected: (v) => setState(() => v ? preps.add(id) : preps.remove(id)),
      );

  Widget _prepsTab() {
    final timeIds = <String>{for (final t in bank.timePreps) t.prep}.toList();
    return Narrow(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        _section('Yer edatları', 'Resimli sahnelerde nesnenin nerede olduğunu sorar.'),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final p in bank.placePreps) _toggle('place:${p.en}', Text('${p.en} • ${p.tr}'), avatar: Pic(p.emoji, size: 22)),
        ]),
        _section('Zaman edatları', 'at seven o\'clock, on Monday, in summer gibi.'),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final t in timeIds)
            _toggle('time:$t', Text('$t  (${bank.timePreps.where((e) => e.prep == t).take(2).map((e) => e.phrase).join(', ')}...)')),
        ]),
        _section('Hareket edatları', 'into, out of, up, down, across gibi.'),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final m in bank.movePreps) _toggle('move:${m.en}', Text('${m.en} • ${m.tr}'), avatar: Pic(m.emoji, size: 22)),
        ]),
        const SizedBox(height: 20),
      ]),
    );
  }

  Widget _structTab() {
    final byLevel = <int, List<Structure>>{};
    for (final s in structures) {
      byLevel.putIfAbsent(s.level, () => []).add(s);
    }
    return Narrow(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        for (final e in (byLevel.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) ...[
          _section('Seviye ${e.key}', e.key == 1 ? 'Başlangıç' : (e.key == 2 ? 'Orta' : 'İleri')),
          for (final s in e.value)
            Card(
              child: CheckboxListTile(
                value: structs.contains(s.id),
                onChanged: (v) => setState(() => v == true ? structs.add(s.id) : structs.remove(s.id)),
                secondary: Pic(s.emoji, size: 34),
                title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${s.desc}\nÖrnek: ${s.example}'),
                isThreeLine: true,
              ),
            ),
        ],
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'İpucu: Kelime de seçersen cümleler o kelimelerle kurulur. Seçmezsen depodaki uygun kelimeler kullanılır.',
            style: TextStyle(color: C.soft.withValues(alpha: 0.9)),
          ),
        ),
      ]),
    );
  }

  Widget _phrasesTab() {
    return Narrow(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        for (final g in bank.phraseGroups)
          Card(
            child: ExpansionTile(
              leading: Checkbox(value: phrases.contains(g.id), onChanged: (v) => setState(() => v == true ? phrases.add(g.id) : phrases.remove(g.id))),
              title: Row(children: [Pic(g.emoji, size: 28), const SizedBox(width: 8), Expanded(child: Text(g.tr, style: const TextStyle(fontWeight: FontWeight.w800)))]),
              subtitle: Text('${g.phrases.length} cümle • Seviye ${g.level}'),
              children: [
                for (final p in g.phrases) ListTile(dense: true, title: Text(p.en), subtitle: Text(p.tr), onTap: () => Sound.I.say(p.en)),
              ],
            ),
          ),
      ]),
    );
  }

  Widget _customTab() {
    return Narrow(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        const SpeechBubble(text: 'Kendi kelime ve cümlelerini ekleyebilirsin. Her satıra: İngilizce | Türkçe | emoji (emoji isteğe bağlı).'),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Btn3D(
              color: C.orange,
              onTap: _addText,
              child: const Text('Yazarak Ekle', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Btn3D(
              color: C.blue,
              onTap: _import,
              child: const Text('Dosyadan Yükle', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        const Text('Dosya .txt ya da .csv olabilir. Ayraç olarak | , = , ; ya da sekme kullanabilirsin.', style: TextStyle(color: C.soft)),
        const SizedBox(height: 10),
        for (var i = 0; i < custom.length; i++)
          Card(
            child: ListTile(
              leading: custom[i].emoji.isEmpty ? Pic(custom[i].isSentence ? '💬' : '🔤', size: 30) : Pic(custom[i].emoji, size: 30),
              title: Text(custom[i].en, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(custom[i].tr.isEmpty ? '(Türkçesi yok)' : custom[i].tr),
              trailing: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => custom.removeAt(i))),
              onTap: () => Sound.I.say(custom[i].en),
            ),
          ),
      ]),
    );
  }

  Future<void> _addText() async {
    final c = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kendi içeriğini yaz'),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 5,
          maxLines: 12,
          decoration: const InputDecoration(hintText: 'apple | elma | 🍎\nI like apples. | Elmaları severim.\nkite | uçurtma'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Ekle')),
        ],
      ),
    );
    if (r == null) return;
    final l = parseCustom(r);
    setState(() => custom.addAll(l));
    if (mounted) toast(context, '${l.length} içerik eklendi.');
  }

  Future<void> _import() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['txt', 'csv', 'tsv']);
      if (files.isEmpty) return;
      final text = utf8.decode(await files.first.readAsBytes(), allowMalformed: true);
      final l = parseCustom(text);
      setState(() => custom.addAll(l));
      if (mounted) toast(context, '${l.length} içerik yüklendi.');
    } catch (e) {
      if (mounted) toast(context, 'Dosya okunamadı.');
    }
  }

  Widget _gamesTab(List<GameType> avail) {
    return Narrow(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        _section('Her oyunda soru sayısı', '$count soru'),
        Slider(value: count.toDouble(), min: 3, max: 12, divisions: 9, label: '$count', onChanged: (v) => setState(() => count = v.round())),
        _section('Son gün', due == null ? 'Belirlenmedi' : '${due!.day}.${due!.month}.${due!.year}'),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.event_rounded),
            label: const Text('Tarih seç'),
            onPressed: () async {
              final now = DateTime.now();
              final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: due ?? now.add(const Duration(days: 7)));
              if (d != null) setState(() => due = DateTime(d.year, d.month, d.day, 23, 59));
            },
          ),
          if (due != null) TextButton(onPressed: () => setState(() => due = null), child: const Text('Kaldır')),
        ]),
        _section('Oyunlar', games.isEmpty ? 'Uygun olan tüm oyunlar oynanır. İstersen sadece bazılarını seç.' : '${games.length} oyun seçili'),
        if (avail.isEmpty) const Text('Oyunları görmek için önce içerik seç.', style: TextStyle(color: C.soft)),
        for (final t in GameType.values)
          Opacity(
            opacity: avail.contains(t) ? 1 : 0.4,
            child: Card(
              child: CheckboxListTile(
                value: games.isEmpty ? avail.contains(t) : games.contains(t.name),
                onChanged: !avail.contains(t)
                    ? null
                    : (v) => setState(() {
                          if (games.isEmpty) games.addAll(avail.map((e) => e.name));
                          v == true ? games.add(t.name) : games.remove(t.name);
                          if (games.length == avail.length) games.clear();
                        }),
                secondary: Pic(t.emoji, size: 32),
                title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(avail.contains(t) ? t.howTo : (t.sentence ? 'Cümle, edat ya da cümle yapısı seçince açılır.' : 'Resimli kelime seçince açılır.')),
              ),
            ),
          ),
        const Card(
          color: Color(0xFFFFF4D6),
          child: ListTile(leading: Pic('🏁', size: 32), title: Text('10 soruluk test', style: TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('Oyunlardan sonra her zaman gelir. Sonuç sana gönderilir.')),
        ),
      ]),
    );
  }

  Future<void> _preview() async {
    if (hw.itemCount == 0) return toast(context, 'Önce içerik seç.');
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonScreen(hw: hw, practice: true)));
    Sound.I.music('menu');
  }

  Future<void> _save() async {
    final h = hw;
    if (LessonBuilder(bank, h, seed: 1).availableTypes.isEmpty) return toast(context, 'Bu içerikle oyun kurulamıyor. Biraz daha içerik ekle.');
    setState(() => saving = true);
    try {
      await Repo.I.saveHomework(widget.classCode, h);
      Sound.I.sfx(Sfx.win);
      if (mounted) {
        toast(context, '"${h.title}" ödevi öğrencilere gönderildi.');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) toast(context, 'Ödev kaydedilemedi. İnternet bağlantını kontrol et.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
