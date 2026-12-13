import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:share_plus/share_plus.dart';

import 'prefs.dart';
import 'repo.dart';

const _timeKeys = {'createdAt', 'lastSeen', 'at', 'due', 'lastAt'};

dynamic _toJson(dynamic v) {
  if (v is Timestamp) return v.toDate().toUtc().toIso8601String();
  if (v is Map) return {for (final e in v.entries) e.key.toString(): _toJson(e.value)};
  if (v is List) return [for (final e in v) _toJson(e)];
  return v;
}

dynamic _fromJson(dynamic v, [String? key]) {
  if (v is String && key != null && _timeKeys.contains(key)) {
    final d = DateTime.tryParse(v);
    return d == null ? v : Timestamp.fromDate(d);
  }
  if (v is Map) return {for (final e in v.entries) e.key.toString(): _fromJson(e.value, e.key.toString())};
  if (v is List) return [for (final e in v) _fromJson(e)];
  return v;
}

/// Sınıf verilerinin yedeği (öğretmenin e-postasına gönderilir).
class Backup {
  static Future<Map<String, dynamic>> build(String code, String claimKey) async {
    final r = Repo.I;
    final cls = await r.classRef(code).get();
    Future<Map<String, dynamic>> col(String name) async {
      final q = await r.classRef(code).collection(name).get();
      return {for (final d in q.docs) d.id: _toJson(d.data())};
    }

    return {
      'app': 'English Class',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'classCode': code,
      'claimKey': claimKey,
      'class': _toJson(cls.data() ?? {}),
      'students': await col('students'),
      'homework': await col('homework'),
      'results': await col('results'),
    };
  }

  static String fileName(String className) {
    final d = DateTime.now();
    final safe = className.replaceAll(RegExp(r'[^A-Za-z0-9ğüşıöçĞÜŞİÖÇ]+'), '_');
    return 'EnglishClass_${safe}_${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.json';
  }

  /// Yedeği hazırlar ve e-posta ekranını açar (öğretmen Gönder'e basar).
  /// Dönüş: 'email' | 'share' | hata mesajı.
  static Future<String> send({required String code, required String claimKey, required String className, required String email}) async {
    final data = await build(code, claimKey);
    final bytes = Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent(' ').convert(data)));
    final name = fileName(className);
    final body = 'English Class sınıf yedeği\n\nSınıf: $className\nSınıf kodu: $code\nÖğrenci sayısı: ${(data['students'] as Map).length}\nÖdev sayısı: ${(data['homework'] as Map).length}\n\nBu dosyayı saklayın. Telefon değişirse English Class > Öğretmen > Yedekten Yükle ile sınıfınızı geri yükleyebilirsiniz.';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await FlutterEmailSender.send(Email(
          subject: 'English Class yedeği - $className',
          recipients: email.isEmpty ? const [] : [email],
          body: body,
          attachments: [EmailAttachment.data(bytes, fileName: name, mimeType: 'application/json')],
        ));
        return 'email';
      } catch (_) {}
    }
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/json', name: name)],
      fileNameOverrides: [name],
      subject: 'English Class yedeği - $className',
      text: body,
    ));
    return 'share';
  }

  /// Yedek dosyasını seçip sınıfı bu cihaza geri yükler. Dönüş: sınıf adı.
  static Future<String?> pickAndRestore() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['json']);
    if (files.isEmpty) return null;
    final bytes = await files.first.readAsBytes();
    final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    return restore(data);
  }

  static Future<String> restore(Map<String, dynamic> data) async {
    if (data['app'] != 'English Class') throw 'Bu dosya bir English Class yedeği değil.';
    final r = Repo.I;
    final uid = await r.ensureSignedIn();
    final code = data['classCode'] as String;
    final key = data['claimKey'] as String;
    final cls = Map<String, dynamic>.from(_fromJson(data['class']) as Map);
    final ref = r.classRef(code);
    final snap = await ref.get();
    if (snap.exists) {
      await ref.update({'teacherUid': uid, 'claimKey': key});
      await ref.update({'claimKey': FieldValue.delete()});
    } else {
      cls['teacherUid'] = uid;
      await ref.set(cls);
      await ref.collection('claims').doc(key).set({'at': FieldValue.serverTimestamp()});
    }
    for (final col in ['students', 'homework', 'results']) {
      final m = (data[col] ?? {}) as Map;
      for (final e in m.entries) {
        await ref.collection(col).doc(e.key as String).set(Map<String, dynamic>.from(_fromJson(e.value) as Map), SetOptions(merge: true));
      }
    }
    final name = (cls['name'] ?? '') as String;
    Prefs.I.addTeacherClass(TeacherClassRef(code, name, key));
    return name;
  }
}
