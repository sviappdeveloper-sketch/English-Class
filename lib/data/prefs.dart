import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class TeacherClassRef {
  TeacherClassRef(this.code, this.name, this.claimKey);
  final String code, name, claimKey;
  Map<String, dynamic> toMap() => {'code': code, 'name': name, 'claimKey': claimKey};
  factory TeacherClassRef.fromMap(Map m) => TeacherClassRef(m['code'] as String, (m['name'] ?? '') as String, (m['claimKey'] ?? '') as String);
}

class StudentSession {
  StudentSession({required this.classCode, required this.studentCode, required this.name, required this.className});
  final String classCode, studentCode, name, className;
  Map<String, dynamic> toMap() => {'classCode': classCode, 'studentCode': studentCode, 'name': name, 'className': className};
  factory StudentSession.fromMap(Map m) => StudentSession(
        classCode: m['classCode'] as String,
        studentCode: m['studentCode'] as String,
        name: (m['name'] ?? '') as String,
        className: (m['className'] ?? '') as String,
      );
}

/// Cihazda tutulan ayarlar ve oturum.
class Prefs {
  Prefs._(this._p);
  static late Prefs I;
  final SharedPreferences _p;

  static Future<void> init() async => I = Prefs._(await SharedPreferences.getInstance());

  String get name => _p.getString('name') ?? '';
  set name(String v) => _p.setString('name', v);

  /// 'teacher' | 'student' | ''
  String get role => _p.getString('role') ?? '';
  set role(String v) => _p.setString('role', v);

  String get avatar => _p.getString('avatar') ?? '🦊';
  set avatar(String v) => _p.setString('avatar', v);

  bool get sound => _p.getBool('sound') ?? true;
  set sound(bool v) => _p.setBool('sound', v);

  bool get music => _p.getBool('music') ?? true;
  set music(bool v) => _p.setBool('music', v);

  /// Günlük seri: son çalışılan gün (yyyy-mm-dd) ve seri uzunluğu.
  String get streakDay => _p.getString('streakDay') ?? '';
  int get streak => _p.getInt('streak') ?? 0;

  /// Bugün çalışıldı olarak işaretler ve yeni seri uzunluğunu döner.
  int markStudyToday() {
    final now = DateTime.now();
    String f(DateTime d) => '${d.year}-${d.month}-${d.day}';
    final today = f(now);
    final y = f(now.subtract(const Duration(days: 1)));
    var s = streak;
    if (streakDay == today) return s;
    s = streakDay == y ? s + 1 : 1;
    _p.setString('streakDay', today);
    _p.setInt('streak', s);
    if (s > bestStreak) _p.setInt('bestStreak', s);
    return s;
  }

  int get currentStreak {
    final now = DateTime.now();
    String f(DateTime d) => '${d.year}-${d.month}-${d.day}';
    if (streakDay == f(now) || streakDay == f(now.subtract(const Duration(days: 1)))) return streak;
    return 0;
  }

  int get bestStreak => _p.getInt('bestStreak') ?? 0;

  /// Yerel istatistikler (rozetler için).
  int stat(String k) => _p.getInt('stat_$k') ?? 0;
  void addStat(String k, [int n = 1]) => _p.setInt('stat_$k', stat(k) + n);

  /// Öğrenilen kelimeler (sözlük için) - kelime metinleri.
  List<String> get learned => _p.getStringList('learned') ?? const [];
  void addLearned(Iterable<String> ids) {
    final s = {...learned, ...ids};
    _p.setStringList('learned', s.toList());
  }

  double get speechRate => _p.getDouble('rate') ?? 0.42;
  set speechRate(double v) => _p.setDouble('rate', v);

  double get textScale => _p.getDouble('textScale') ?? 1.0;
  set textScale(double v) => _p.setDouble('textScale', v);

  List<TeacherClassRef> get teacherClasses {
    final s = _p.getString('teacherClasses');
    if (s == null) return [];
    return [for (final m in jsonDecode(s) as List) TeacherClassRef.fromMap(m as Map)];
  }

  set teacherClasses(List<TeacherClassRef> l) => _p.setString('teacherClasses', jsonEncode(l.map((e) => e.toMap()).toList()));

  void addTeacherClass(TeacherClassRef r) {
    final l = teacherClasses.where((e) => e.code != r.code).toList()..add(r);
    teacherClasses = l;
  }

  void removeTeacherClass(String code) => teacherClasses = teacherClasses.where((e) => e.code != code).toList();

  StudentSession? get session {
    final s = _p.getString('studentSession');
    return s == null ? null : StudentSession.fromMap(jsonDecode(s) as Map);
  }

  set session(StudentSession? v) => v == null ? _p.remove('studentSession') : _p.setString('studentSession', jsonEncode(v.toMap()));

  /// Bir önceki sınıf (çıkış yapınca tekrar katılmayı kolaylaştırmak için).
  String get lastClassCode => _p.getString('lastClassCode') ?? '';
  set lastClassCode(String v) => _p.setString('lastClassCode', v);
  String get lastStudentCode => _p.getString('lastStudentCode') ?? '';
  set lastStudentCode(String v) => _p.setString('lastStudentCode', v);

  /// Bekleyen veri isteği kimliği.
  String get pendingRequest => _p.getString('pendingRequest') ?? '';
  set pendingRequest(String v) => _p.setString('pendingRequest', v);

  Future<void> clearStudentLocal() async {
    await _p.remove('studentSession');
    await _p.remove('pendingRequest');
  }
}
