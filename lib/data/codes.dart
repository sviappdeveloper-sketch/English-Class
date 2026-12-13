import 'dart:math';

final _rnd = Random.secure();

const _upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
const _lower = 'abcdefghijkmnpqrstuvwxyz';
const _digits = '23456789';

/// Sınıf kodu: 10 haneli, büyük harf, küçük harf ve rakamdan oluşan şifre.
String newClassCode() {
  final all = _upper + _lower + _digits;
  final chars = <String>[
    _upper[_rnd.nextInt(_upper.length)],
    _lower[_rnd.nextInt(_lower.length)],
    _digits[_rnd.nextInt(_digits.length)],
    for (var i = 0; i < 7; i++) all[_rnd.nextInt(all.length)],
  ]..shuffle(_rnd);
  return chars.join();
}

/// Öğrenci kodu: 6 haneli, karışmayan büyük harf ve rakamlar.
String newStudentCode() {
  const all = _upper + _digits;
  return List.generate(6, (_) => all[_rnd.nextInt(all.length)]).join();
}

/// Öğretmenin belirlediği öğrenci kodu: 4-12 harf/rakam (büyük harfe çevrilir).
String normStudentCode(String s) => s.trim().toUpperCase().replaceAll(' ', '');
bool isValidStudentCode(String s) => RegExp(r'^[A-Z0-9]{4,12}$').hasMatch(normStudentCode(s));

/// Yedek sahiplik anahtarı.
String newClaimKey() {
  const all = _upper + _lower + _digits;
  return List.generate(24, (_) => all[_rnd.nextInt(all.length)]).join();
}

bool isValidClassCode(String c) =>
    c.length == 10 && RegExp(r'^[A-Za-z0-9]+$').hasMatch(c);

String normName(String s) {
  var t = s.trim().replaceAll(RegExp(r'\s+'), ' ');
  const map = {'I': 'ı', 'İ': 'i', 'Ç': 'ç', 'Ş': 'ş', 'Ğ': 'ğ', 'Ü': 'ü', 'Ö': 'ö'};
  map.forEach((k, v) => t = t.replaceAll(k, v));
  return t.toLowerCase();
}
