import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : (v is String ? DateTime.tryParse(v) : null);

class ClassInfo {
  ClassInfo({
    required this.code,
    required this.name,
    required this.teacherName,
    this.teacherUid = '',
    this.backupEmail = '',
    this.createdAt,
  });
  final String code;
  final String name;
  final String teacherName;
  final String teacherUid;
  final String backupEmail;
  final DateTime? createdAt;

  factory ClassInfo.fromMap(String code, Map<String, dynamic> m) => ClassInfo(
        code: code,
        name: (m['name'] ?? '') as String,
        teacherName: (m['teacherName'] ?? '') as String,
        teacherUid: (m['teacherUid'] ?? '') as String,
        backupEmail: (m['backupEmail'] ?? '') as String,
        createdAt: _ts(m['createdAt']),
      );
}

class HwProgress {
  HwProgress({this.best = 0, this.stars = 0, this.done = false, this.tries = 0, this.lastAt});
  final int best;
  final int stars;
  final bool done;
  final int tries;
  final DateTime? lastAt;

  factory HwProgress.fromMap(Map m) => HwProgress(
        best: (m['best'] ?? 0) as int,
        stars: (m['stars'] ?? 0) as int,
        done: (m['done'] ?? false) as bool,
        tries: (m['tries'] ?? 0) as int,
        lastAt: _ts(m['lastAt']),
      );

  Map<String, dynamic> toMap() => {
        'best': best,
        'stars': stars,
        'done': done,
        'tries': tries,
        'lastAt': lastAt == null ? null : Timestamp.fromDate(lastAt!),
      };
}

class Student {
  Student({
    required this.code,
    required this.name,
    this.deviceUid,
    this.joined = false,
    this.progress = const {},
    this.stars = 0,
    this.lastSeen,
    this.createdAt,
  });
  final String code;
  final String name;
  final String? deviceUid;
  final bool joined;
  final Map<String, HwProgress> progress;
  final int stars;
  final DateTime? lastSeen;
  final DateTime? createdAt;

  factory Student.fromMap(String code, Map<String, dynamic> m) {
    final p = <String, HwProgress>{};
    final raw = m['progress'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is Map) p[k as String] = HwProgress.fromMap(v);
      });
    }
    return Student(
      code: code,
      name: (m['name'] ?? '') as String,
      deviceUid: m['deviceUid'] as String?,
      joined: (m['joined'] ?? false) as bool,
      progress: p,
      stars: (m['stars'] ?? 0) as int,
      lastSeen: _ts(m['lastSeen']),
      createdAt: _ts(m['createdAt']),
    );
  }
}

class CustomItem {
  CustomItem(this.en, this.tr, this.emoji);
  final String en;
  final String tr;
  final String emoji;

  bool get isSentence => en.trim().contains(' ') && RegExp(r'[.!?]$').hasMatch(en.trim()) || en.trim().split(' ').length > 3;

  Map<String, dynamic> toMap() => {'en': en, 'tr': tr, 'emoji': emoji};
  factory CustomItem.fromMap(Map m) => CustomItem((m['en'] ?? '') as String, (m['tr'] ?? '') as String, (m['emoji'] ?? '') as String);
}

class Homework {
  Homework({
    this.id = '',
    required this.title,
    this.words = const [],
    this.preps = const [],
    this.structures = const [],
    this.phrases = const [],
    this.custom = const [],
    this.games = const [],
    this.count = 5,
    this.createdAt,
    this.due,
    this.active = true,
  });
  final String id;
  final String title;

  /// Kelime kimlikleri (depodaki).
  final List<String> words;

  /// 'place:in', 'time:at', 'move:into' biçiminde.
  final List<String> preps;

  /// Cümle yapısı kimlikleri.
  final List<String> structures;

  /// Hazır cümle grup kimlikleri.
  final List<String> phrases;
  final List<CustomItem> custom;

  /// Oyun türü adları. Boşsa uygun olan hepsi.
  final List<String> games;

  /// Her oyunda soru sayısı.
  final int count;
  final DateTime? createdAt;
  final DateTime? due;
  final bool active;

  int get itemCount => words.length + preps.length + structures.length + phrases.length + custom.length;

  Map<String, dynamic> toMap() => {
        'title': title,
        'words': words,
        'preps': preps,
        'structures': structures,
        'phrases': phrases,
        'custom': custom.map((e) => e.toMap()).toList(),
        'games': games,
        'count': count,
        'createdAt': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
        'due': due == null ? null : Timestamp.fromDate(due!),
        'active': active,
      };

  factory Homework.fromMap(String id, Map<String, dynamic> m) => Homework(
        id: id,
        title: (m['title'] ?? '') as String,
        words: List<String>.from(m['words'] ?? const []),
        preps: List<String>.from(m['preps'] ?? const []),
        structures: List<String>.from(m['structures'] ?? const []),
        phrases: List<String>.from(m['phrases'] ?? const []),
        custom: [for (final c in (m['custom'] ?? const []) as List) CustomItem.fromMap(c as Map)],
        games: List<String>.from(m['games'] ?? const []),
        count: (m['count'] ?? 5) as int,
        createdAt: _ts(m['createdAt']),
        due: _ts(m['due']),
        active: (m['active'] ?? true) as bool,
      );
}

class ResultEntry {
  ResultEntry({
    required this.id,
    required this.studentCode,
    required this.studentName,
    required this.homeworkId,
    required this.title,
    required this.score,
    required this.total,
    required this.stars,
    this.gameScore = 0,
    this.gameTotal = 0,
    this.at,
  });
  final String id, studentCode, studentName, homeworkId, title;
  final int score, total, stars, gameScore, gameTotal;
  final DateTime? at;

  factory ResultEntry.fromMap(String id, Map<String, dynamic> m) => ResultEntry(
        id: id,
        studentCode: (m['studentCode'] ?? '') as String,
        studentName: (m['studentName'] ?? '') as String,
        homeworkId: (m['homeworkId'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        score: (m['score'] ?? 0) as int,
        total: (m['total'] ?? 10) as int,
        stars: (m['stars'] ?? 0) as int,
        gameScore: (m['gameScore'] ?? 0) as int,
        gameTotal: (m['gameTotal'] ?? 0) as int,
        at: _ts(m['at']),
      );
}

class DataRequest {
  DataRequest({
    required this.id,
    required this.studentCode,
    required this.name,
    required this.uid,
    required this.status,
    this.kind = 'join',
    this.createdAt,
  });
  final String id, studentCode, name, uid, status;

  /// 'join' (sınıfa katılma) | 'restore' (yeni telefona bilgileri yükleme)
  final String kind;
  bool get isRestore => kind == 'restore';
  final DateTime? createdAt;

  factory DataRequest.fromMap(String id, Map<String, dynamic> m) => DataRequest(
        id: id,
        studentCode: (m['studentCode'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        uid: (m['uid'] ?? '') as String,
        status: (m['status'] ?? 'pending') as String,
        kind: (m['kind'] ?? 'join') as String,
        createdAt: _ts(m['createdAt']),
      );
}
