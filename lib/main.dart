import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'content/bank.dart';
import 'data/prefs.dart';
import 'data/repo.dart';
import 'firebase_options.dart';
import 'screens/student_home.dart';
import 'screens/teacher_home.dart';
import 'screens/welcome.dart';
import 'ui/pic.dart';
import 'ui/sound.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

/// Ayarlar değişince uygulamayı yeniden çizmek için.
final appTick = ValueNotifier(0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  runApp(const EnglishClassApp());
}

class EnglishClassApp extends StatelessWidget {
  const EnglishClassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: appTick,
      builder: (context, _, _) => MaterialApp(
        title: 'English Class',
        debugShowCheckedModeBanner: false,
        theme: appTheme(Prefs.I.textScale),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(Prefs.I.textScale)), child: child!);
        },
        home: const Splash(),
      ),
    );
  }
}

Widget homeForRole() {
  final p = Prefs.I;
  if (p.name.isEmpty || p.role.isEmpty) return const WelcomeScreen();
  return p.role == 'teacher' ? const TeacherHome() : const StudentHome();
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  String? error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => error = null);
    try {
      await Future.wait([
        Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
        ContentBank.load(),
        Pics.load(),
        Future.delayed(const Duration(milliseconds: 1400)),
      ]);
      await Sound.I.init();
      try {
        await Repo.I.ensureSignedIn().timeout(const Duration(seconds: 12));
      } catch (_) {}
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, _, _) => homeForRole(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ));
    } catch (e) {
      setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.sun, C.purple])),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.3, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: ClipRRect(borderRadius: BorderRadius.circular(48), child: Image.asset('assets/brand/logo_512.png', width: 210)),
            ),
            const SizedBox(height: 18),
            const AppTitle(size: 44, light: true),
            const SizedBox(height: 26),
            if (error == null)
              const SizedBox(width: 34, height: 34, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4))
            else ...[
              const Text('Bir sorun oldu. İnternet bağlantını kontrol et.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Btn3D(color: C.orange, onTap: _init, child: const Text('Tekrar Dene')),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Renkli harflerle "English Class" yazısı.
class AppTitle extends StatelessWidget {
  const AppTitle({super.key, this.size = 36, this.light = false});
  final double size;
  final bool light;
  @override
  Widget build(BuildContext context) {
    const word = 'English Class';
    var i = 0;
    return Text.rich(
      TextSpan(children: [
        for (final ch in word.split(''))
          TextSpan(
            text: ch,
            style: TextStyle(
              color: ch == ' ' ? null : (light ? Colors.white : C.tiles[(i++) % C.tiles.length]),
              shadows: light ? const [Shadow(color: Color(0x665B2DB8), blurRadius: 0, offset: Offset(0, 4))] : const [Shadow(color: Color(0x33000000), blurRadius: 0, offset: Offset(0, 3))],
            ),
          ),
      ]),
      style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w700, fontSize: size, letterSpacing: 1),
    );
  }
}
