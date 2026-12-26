// Başlangıç dosyasındaki her ekipman için QR kodu üretir (K9), sona da kontrol
// hanesi hatalı bir kod ekler. Çıktı tarayıcıda açılır veya yazdırılır.
//
//   dart uret.dart ../ornek/baslangic.json qr_kodlari.html
import 'dart:convert';
import 'dart:io';

import 'package:qr/qr.dart';

import '../modul/lib/senkron_modul.dart';

String _svg(String metin) {
  final kod = QrImage(QrCode.fromData(
      data: metin, errorCorrectLevel: QrErrorCorrectLevel.Q));
  final n = kod.moduleCount;
  final yol = StringBuffer();
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (kod.isDark(y, x)) yol.write('M$x ${y}h1v1h-1z');
    }
  }
  return '<svg viewBox="-4 -4 ${n + 8} ${n + 8}"><path d="$yol"/></svg>';
}

String _kart(String baslik, String metin, {bool hatali = false}) =>
    '<figure${hatali ? ' class="hatali"' : ''}>${_svg(metin)}'
    '<figcaption>${htmlEscape.convert(baslik)}<code>$metin</code></figcaption></figure>';

void main(List<String> a) {
  final b = Baslangic.jsondan(jsonDecode(utf8.decode(File(a[0]).readAsBytesSync())));
  final ilk = b.ekipmanlar.keys.first;
  final yanlis =
      ((int.parse(kontrolHanesi(ilk)) + 1) % 100).toString().padLeft(2, '0');
  final kartlar = [
    for (final e in b.ekipmanlar.values) _kart(e.ad, qrMetni(e.id)),
    _kart('Kontrol hanesi hatalı', 'EKP-$ilk-$yanlis', hatali: true),
  ];
  File(a[1]).writeAsStringSync('''
<!doctype html>
<html lang="tr"><meta charset="utf-8"><title>Ekipman QR kodları</title>
<meta name="viewport" content="width=device-width">
<style>
body { font: 16px "Segoe UI", Roboto, sans-serif; margin: 32px; color: #16242b; background: #fff }
h1 { font-size: 20px }
main { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 40px }
figure { margin: 0; border: 1px solid #c9d1d4; border-radius: 8px; padding: 12px; break-inside: avoid }
figcaption { text-align: center } code { display: block; font-size: 18px; margin-top: 4px }
.hatali { border: 2px dashed #b3261e } .hatali figcaption { color: #b3261e }
</style>
<h1>Ekipman QR kodları</h1>
<main>${kartlar.join('\n')}</main></html>
''');
  stdout.writeln('${a[1]}: ${kartlar.length} kod');
}
