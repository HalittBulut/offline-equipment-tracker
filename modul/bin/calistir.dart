// Komut satırı: dart calistir.dart baslangic.json komutlar.jsonl > sonuclar.jsonl
import 'dart:convert';
import 'dart:io';

import '../lib/src/baslangic.dart';
import '../lib/src/komut_isleyici.dart';

void main(List<String> argumanlar) {
  if (argumanlar.length != 2) {
    stderr.writeln('Kullanım: calistir baslangic.json komutlar.jsonl > sonuclar.jsonl');
    exitCode = 2;
    return;
  }
  // Baytlar açıkça UTF-8 çözülür ve yazılır: Windows konsolunun dil ayarı etkilemez.
  String oku(String yol) => utf8.decode(File(yol).readAsBytesSync());

  final isleyici = KomutIsleyici(Baslangic.jsondan(jsonDecode(oku(argumanlar[0]))));
  for (final satir in const LineSplitter().convert(oku(argumanlar[1]))) {
    if (satir.trim().isEmpty) continue;
    stdout.add(utf8.encode('${jsonEncode(isleyici.isle(jsonDecode(satir)))}\n'));
  }
}
