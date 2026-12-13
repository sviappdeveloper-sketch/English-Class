import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'codes.dart';
import 'models.dart';

enum JoinResult { ok, noClass, noStudent, wrongName, needsApproval, badCode }

class BoardEntry {
  BoardEntry(this.uid, this.name, this.stars, this.avatar);
  final String uid, name, avatar;
  final int stars;
}

/// Bulut veritabanı işlemleri.
class Repo {
  Repo._();
  static final Repo I = Repo._();

  FirebaseFirestore get db => FirebaseFirestore.instance;
  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<String> ensureSignedIn() async {
    final a = FirebaseAuth.instance;
    if (a.currentUser == null) await a.signInAnonymously();
    return a.currentUser!.uid;
  }

  DocumentReference<Map<String, dynamic>> classRef(String c) => db.collection('classes').doc(c);
  CollectionReference<Map<String, dynamic>> students(String c) => classRef(c).collection('students');
  CollectionReference<Map<String, dynamic>> homework(String c) => classRef(c).collection('homework');
  CollectionReference<Map<String, dynamic>> results(String c) => classRef(c).collection('results');
  CollectionReference<Map<String, dynamic>> requests(String c) => classRef(c).collection('requests');
  CollectionReference<Map<String, dynamic>> board(String c) => classRef(c).collection('board');

  // ---------------- öğretmen ----------------
  Future<(String code, String claimKey)> createClass({required String name, required String teacherName, required String backupEmail}) async {
    await ensureSignedIn();
    String code;
    while (true) {
      code = newClassCode();
      final s = await classRef(code).get();
      if (!s.exists) break;
    }
    final claim = newClaimKey();
    await classRef(code).set({
      'name': name,
      'teacherName': teacherName,
      'teacherUid': uid,
      'backupEmail': backupEmail,
      'leaderboard': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await classRef(code).collection('claims').doc(claim).set({'at': FieldValue.serverTimestamp()});
    return (code, claim);
  }

  Stream<ClassInfo?> watchClass(String c) =>
      classRef(c).snapshots().map((s) => s.exists ? ClassInfo.fromMap(c, s.data()!) : null);

  Stream<bool> watchLeaderboard(String c) => classRef(c).snapshots().map((s) => (s.data()?['leaderboard'] ?? true) as bool);

  Future<void> updateClass(String c, Map<String, dynamic> m) => classRef(c).update(m);

  Stream<List<Student>> watchStudents(String c) => students(c).snapshots().map((q) {
        final l = [for (final d in q.docs) Student.fromMap(d.id, d.data())];
        l.sort((a, b) => normName(a.name).compareTo(normName(b.name)));
        return l;
      });

  /// Öğrenci ekler. [wanted] verilirse öğretmenin belirlediği kod kullanılır.
  /// Kod geçersizse ya da kullanılıyorsa 'bad:' / 'taken:' ile başlayan hata fırlatır.
  Future<String> addStudent(String c, String name, {String? wanted}) async {
    String code;
    if (wanted != null && wanted.trim().isNotEmpty) {
      code = normStudentCode(wanted);
      if (!isValidStudentCode(code)) throw 'bad:$code';
      if ((await students(c).doc(code).get()).exists) throw 'taken:$code';
    } else {
      while (true) {
        code = newStudentCode();
        final s = await students(c).doc(code).get();
        if (!s.exists) break;
      }
    }
    await students(c).doc(code).set({
      'name': name.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'joined': false,
      'stars': 0,
      'progress': {},
    });
    return code;
  }

  Future<void> renameStudent(String c, String code, String name) => students(c).doc(code).update({'name': name.trim()});
  Future<void> removeStudent(String c, String code) => students(c).doc(code).delete();

  /// Öğrenciyi sınıftan çıkarır ama bilgilerini saklar. Geri dönmek için yine onay gerekir.
  Future<void> kickStudent(String c, String code) async {
    final st = await students(c).doc(code).get();
    final old = st.data()?['deviceUid'] as String?;
    await students(c).doc(code).update({'deviceUid': null, 'joined': false});
    if (old != null) {
      try {
        await board(c).doc(old).delete();
      } catch (_) {}
    }
  }

  /// Öğrencinin kodunu değiştirir; ilerlemesi ve sonuçları yeni koda taşınır.
  Future<void> changeStudentCode(String c, String oldCode, String wanted) async {
    final code = normStudentCode(wanted);
    if (!isValidStudentCode(code)) throw 'bad:$code';
    if (code == oldCode) return;
    if ((await students(c).doc(code).get()).exists) throw 'taken:$code';
    final old = await students(c).doc(oldCode).get();
    if (!old.exists) return;
    await students(c).doc(code).set(old.data()!);
    final rs = await results(c).where('studentCode', isEqualTo: oldCode).get();
    for (final d in rs.docs) {
      await d.reference.update({'studentCode': code});
    }
    await students(c).doc(oldCode).delete();
  }

  Stream<List<Homework>> watchHomework(String c) => homework(c).snapshots().map((q) {
        final l = [for (final d in q.docs) Homework.fromMap(d.id, d.data())];
        l.sort((a, b) => (b.createdAt ?? DateTime(2100)).compareTo(a.createdAt ?? DateTime(2100)));
        return l;
      });

  Future<void> saveHomework(String c, Homework h) async {
    if (h.id.isEmpty) {
      await homework(c).add(h.toMap());
    } else {
      await homework(c).doc(h.id).set(h.toMap());
    }
  }

  Future<void> setHomeworkActive(String c, String id, bool v) => homework(c).doc(id).update({'active': v});
  Future<void> deleteHomework(String c, String id) => homework(c).doc(id).delete();

  Stream<List<ResultEntry>> watchResults(String c) => results(c).snapshots().map((q) {
        final l = [for (final d in q.docs) ResultEntry.fromMap(d.id, d.data())];
        l.sort((a, b) => (b.at ?? DateTime(2000)).compareTo(a.at ?? DateTime(2000)));
        return l;
      });

  Stream<List<Map<String, dynamic>>> watchResultMaps(String c) => results(c).snapshots().map((q) => [for (final d in q.docs) d.data()]);

  Stream<List<DataRequest>> watchRequests(String c) => requests(c).snapshots().map((q) {
        final l = [for (final d in q.docs) DataRequest.fromMap(d.id, d.data())];
        l.sort((a, b) => (b.createdAt ?? DateTime(2100)).compareTo(a.createdAt ?? DateTime(2100)));
        return l;
      });

  /// Öğrencinin verilerini yeni cihazına gönderir.
  Future<void> approveRequest(String c, DataRequest r) async {
    final st = await students(c).doc(r.studentCode).get();
    final old = st.data()?['deviceUid'] as String?;
    await students(c).doc(r.studentCode).update({'deviceUid': r.uid, 'joined': true});
    if (old != null && old != r.uid) {
      try {
        await board(c).doc(old).delete();
      } catch (_) {}
    }
    await requests(c).doc(r.id).update({'status': 'approved'});
  }

  Future<void> denyRequest(String c, DataRequest r) => requests(c).doc(r.id).update({'status': 'denied'});
  Future<void> deleteRequest(String c, String id) => requests(c).doc(id).delete();

  Future<void> deleteClass(String c) async {
    for (final col in ['students', 'homework', 'results', 'requests', 'board']) {
      final q = await classRef(c).collection(col).get();
      for (final d in q.docs) {
        await d.reference.delete();
      }
    }
    await classRef(c).delete();
  }

  // ---------------- öğrenci ----------------
  Future<ClassInfo?> getClass(String c) async {
    await ensureSignedIn();
    final s = await classRef(c).get();
    return s.exists ? ClassInfo.fromMap(c, s.data()!) : null;
  }

  Future<(JoinResult, Student?)> join(String c, String studentCode, String name) async {
    await ensureSignedIn();
    final cs = await classRef(c).get();
    if (!cs.exists) return (JoinResult.noClass, null);
    final s = await students(c).doc(studentCode).get();
    if (!s.exists) return (JoinResult.noStudent, null);
    final st = Student.fromMap(studentCode, s.data()!);
    if (normName(st.name) != normName(name)) return (JoinResult.wrongName, st);
    // Öğretmen onaylamadan kimse sınıfa giremez.
    if (st.deviceUid != uid || !st.joined) return (JoinResult.needsApproval, st);
    await students(c).doc(studentCode).update({'lastSeen': FieldValue.serverTimestamp()});
    return (JoinResult.ok, st);
  }

  Future<String> sendDataRequest(String c, String studentCode, String name, {String kind = 'join'}) async {
    await ensureSignedIn();
    final d = await requests(c).add({
      'studentCode': studentCode,
      'name': name,
      'kind': kind,
      'uid': uid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return d.id;
  }

  Stream<String?> watchRequestStatus(String c, String id) =>
      requests(c).doc(id).snapshots().map((s) => s.data()?['status'] as String?);

  Stream<Student?> watchStudent(String c, String code) =>
      students(c).doc(code).snapshots().map((s) => s.exists ? Student.fromMap(code, s.data()!) : null);

  Future<void> leaveClass(String c, String code) async {
    try {
      await students(c).doc(code).update({'joined': false, 'lastSeen': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  Future<void> touch(String c, String code, {String? avatar, Map<String, dynamic>? streak}) => students(c).doc(code).update({
        'lastSeen': FieldValue.serverTimestamp(),
        if (avatar != null) 'avatar': avatar,
        if (streak != null) 'streak': streak,
      });

  /// Oyun ve test sonucunu kaydeder.
  Future<void> saveLessonResult({
    required String classCode,
    required String studentCode,
    required String studentName,
    required Homework hw,
    required int score,
    required int total,
    required int stars,
    required int gameScore,
    required int gameTotal,
    required List<String> wrong,
    required HwProgress? prev,
    required int earnedStars,
  }) async {
    final best = prev == null ? score : (score > prev.best ? score : prev.best);
    final bestStars = prev == null ? stars : (stars > prev.stars ? stars : prev.stars);
    await students(classCode).doc(studentCode).update({
      'progress.${hw.id}': HwProgress(best: best, stars: bestStars, done: true, tries: (prev?.tries ?? 0) + 1, lastAt: DateTime.now()).toMap(),
      'stars': FieldValue.increment(earnedStars),
      'lastSeen': FieldValue.serverTimestamp(),
    });
    await results(classCode).add({
      'studentCode': studentCode,
      'studentName': studentName,
      'homeworkId': hw.id,
      'title': hw.title,
      'score': score,
      'total': total,
      'stars': stars,
      'gameScore': gameScore,
      'gameTotal': gameTotal,
      'wrong': wrong.take(30).toList(),
      'uid': uid,
      'at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addStars(String c, String code, int n) => students(c).doc(code).update({
        'stars': FieldValue.increment(n),
        'lastSeen': FieldValue.serverTimestamp(),
      });

  Future<void> setBoard(String c, {required String name, required int stars, required String avatar}) async {
    await ensureSignedIn();
    await board(c).doc(uid).set({'name': name, 'stars': stars, 'avatar': avatar, 'at': FieldValue.serverTimestamp()});
  }

  Stream<List<BoardEntry>> watchBoard(String c) => board(c).snapshots().map((q) {
        final l = [
          for (final d in q.docs)
            BoardEntry(d.id, (d.data()['name'] ?? '') as String, (d.data()['stars'] ?? 0) as int, (d.data()['avatar'] ?? '🙂') as String)
        ];
        l.sort((a, b) => b.stars.compareTo(a.stars));
        return l;
      });
}
