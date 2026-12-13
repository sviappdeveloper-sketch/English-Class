import 'package:material_ui/material_ui.dart';

import '../data/prefs.dart';
import '../main.dart';
import '../ui/pic.dart';
import '../ui/sound.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'student_home.dart';
import 'teacher_home.dart';

const avatars = ['🦊', '🐼', '🐯', '🐸', '🐵', '🐰', '🦁', '🐨', '🐶', '🐱', '🦄', '🐧', '🐙', '🦖', '🐬', '🦉', '🐻', '🐮', '🐷', '🦋'];

/// İlk açılış: isim, sonra Öğretmenim / Öğrenciyim seçimi.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final name = TextEditingController(text: Prefs.I.name);
  int step = 0;
  String role = '';
  String avatar = Prefs.I.avatar;

  @override
  void initState() {
    super.initState();
    Sound.I.music('menu');
  }

  void _toStep(int s) => setState(() => step = s);

  void _done() {
    Prefs.I.name = name.text.trim();
    Prefs.I.role = role;
    if (role == 'student') Prefs.I.avatar = avatar;
    Sound.I.sfx(Sfx.win);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => role == 'teacher' ? const TeacherHome() : const StudentHome()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Bg(
        child: SafeArea(
          child: Narrow(
            max: 560,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0.15, 0), end: Offset.zero).animate(a), child: c)),
              child: [_nameStep(), _roleStep(), _avatarStep()][step],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nameStep() {
    return ListView(key: const ValueKey(0), padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 10),
      Center(child: ClipRRect(borderRadius: BorderRadius.circular(40), child: Image.asset('assets/brand/logo_512.png', width: 170))),
      const SizedBox(height: 12),
      const Center(child: AppTitle(size: 40)),
      const SizedBox(height: 6),
      const Text('İngilizceyi oynayarak öğren!', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.soft)),
      const SizedBox(height: 28),
      const SpeechBubble(text: 'Hello! Ben Bilge Baykuş. Senin adın ne?'),
      const SizedBox(height: 12),
      TextField(
        controller: name,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        decoration: const InputDecoration(labelText: 'Adın ve soyadın', prefixIcon: Icon(Icons.badge_rounded)),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => name.text.trim().length >= 2 ? _toStep(1) : null,
      ),
      const SizedBox(height: 20),
      Btn3D(color: C.green, expand: true, onTap: name.text.trim().length >= 2 ? () => _toStep(1) : null, child: const Text('Devam')),
    ]);
  }

  Widget _roleStep() {
    return ListView(key: const ValueKey(1), padding: const EdgeInsets.all(24), children: [
      Align(alignment: Alignment.centerLeft, child: RoundIcon(icon: Icons.arrow_back_rounded, onTap: () => _toStep(0))),
      const SizedBox(height: 8),
      SpeechBubble(text: 'Merhaba ${name.text.trim().split(' ').first}! Sen kimsin?'),
      const SizedBox(height: 22),
      _roleCard('teacher', '🧑‍🏫', 'Öğretmenim', 'Sınıf kurarım, öğrencilerimi eklerim ve ödev veririm.', C.purple),
      const SizedBox(height: 16),
      _roleCard('student', '🧒', 'Öğrenciyim', 'Öğretmenimin verdiği kodla sınıfa katılır, oyun oynarım.', C.orange),
      const SizedBox(height: 22),
      Btn3D(
        color: C.green,
        expand: true,
        onTap: role.isEmpty ? null : () => role == 'student' ? _toStep(2) : _done(),
        child: Text(role == 'student' ? 'Devam' : 'Başla'),
      ),
    ]);
  }

  Widget _roleCard(String r, String e, String title, String sub, Color col) {
    final sel = role == r;
    return GestureDetector(
      onTap: () {
        Sound.I.sfx(Sfx.tap);
        setState(() => role = r);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: sel ? col : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: col, width: 3),
          boxShadow: [BoxShadow(color: col.withValues(alpha: sel ? 0.4 : 0.12), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Row(children: [
          sel ? FloatingPic(e, size: 84) : Pic(e, size: 84),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontFamily: 'Fredoka', fontSize: 26, fontWeight: FontWeight.w700, color: sel ? Colors.white : C.ink)),
              const SizedBox(height: 4),
              Text(sub, style: TextStyle(fontWeight: FontWeight.w700, color: sel ? Colors.white : C.soft)),
            ]),
          ),
          if (sel) const Icon(Icons.check_circle_rounded, color: Colors.white, size: 34),
        ]),
      ),
    );
  }

  Widget _avatarStep() {
    return ListView(key: const ValueKey(2), padding: const EdgeInsets.all(24), children: [
      Align(alignment: Alignment.centerLeft, child: RoundIcon(icon: Icons.arrow_back_rounded, onTap: () => _toStep(1))),
      const SizedBox(height: 4),
      Center(child: FloatingPic(avatar, size: 130)),
      const SizedBox(height: 6),
      const Text('Kendine bir karakter seç!', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Fredoka', fontSize: 26, fontWeight: FontWeight.w700)),
      const SizedBox(height: 14),
      AvatarGrid(selected: avatar, onPick: (a) => setState(() => avatar = a)),
      const SizedBox(height: 20),
      Btn3D(color: C.green, expand: true, onTap: _done, child: const Text('Hadi Başlayalım!')),
    ]);
  }
}

class AvatarGrid extends StatelessWidget {
  const AvatarGrid({super.key, required this.selected, required this.onPick});
  final String selected;
  final ValueChanged<String> onPick;
  @override
  Widget build(BuildContext context) {
    return Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
      for (final a in avatars)
        GestureDetector(
          onTap: () {
            Sound.I.sfx(Sfx.pop);
            onPick(a);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: a == selected ? C.sun : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: a == selected ? C.orange : Colors.transparent, width: 3),
            ),
            child: Pic(a, size: 52),
          ),
        ),
    ]);
  }
}

/// Rol değiştirmek için hoş geldin ekranına döner.
void restartWelcome(BuildContext context) {
  Prefs.I.role = '';
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
  appTick.value++;
}
