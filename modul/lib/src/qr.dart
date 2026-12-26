/// K9. QR metni: EKP-<ekipman>-<kontrol>
library;

final _bicim = RegExp(r'^EKP-([A-Za-z0-9]+)-([0-9]{2})$');

/// Ekipman numarasındaki karakterlerin ASCII kodları toplamı mod 100, iki hane.
String kontrolHanesi(String ekipman) {
  final toplam = ekipman.codeUnits.fold(0, (t, kod) => t + kod);
  return (toplam % 100).toString().padLeft(2, '0');
}

String qrMetni(String ekipman) => 'EKP-$ekipman-${kontrolHanesi(ekipman)}';

/// QR metnindeki ekipman numarası. Biçim yanlışsa veya kontrol hanesi
/// tutmuyorsa null (QR_GECERSIZ).
String? qrCoz(String metin) {
  final eslesme = _bicim.firstMatch(metin);
  if (eslesme == null) return null;
  final ekipman = eslesme.group(1)!;
  return eslesme.group(2) == kontrolHanesi(ekipman) ? ekipman : null;
}
