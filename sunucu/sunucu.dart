// HTTP sunucusu: dart sunucu.dart [baslangic.json] [port]
//
//   GET  /baslangic  başlangıç verisi
//   POST /senkron    {"islemler": [...]} -> SenkronYaniti
//
// Kural içermez, iki uç nokta da yalnızca modülü çağırır. Kayıt bellektedir,
// sunucu kapanınca silinir.
import 'dart:convert';
import 'dart:io';

import '../modul/lib/senkron_modul.dart';

Future<void> main(List<String> argumanlar) async {
  final dosya = argumanlar.isNotEmpty ? argumanlar[0] : 'ornek/baslangic.json';
  final port = argumanlar.length > 1 ? int.parse(argumanlar[1]) : 8080;

  final baslangic =
      Baslangic.jsondan(jsonDecode(utf8.decode(File(dosya).readAsBytesSync())));
  final sunucu = Sunucu(baslangic);

  final http = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('Baslangic dosyasi: $dosya');
  stdout.writeln('Emulatorden adres: http://10.0.2.2:$port');
  for (final arayuz
      in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
    for (final adres in arayuz.addresses) {
      stdout.writeln('Telefondan adres : http://${adres.address}:$port  (${arayuz.name})');
    }
  }

  await for (final istek in http) {
    try {
      await _yanitla(istek, sunucu);
    } catch (hata) {
      // Bozuk bir istek sunucuyu düşürmesin.
      stderr.writeln('${istek.method} ${istek.uri.path}: $hata');
      try {
        istek.response.statusCode = HttpStatus.badRequest;
        await istek.response.close();
      } catch (_) {}
    }
  }
}

Future<void> _yanitla(HttpRequest istek, Sunucu sunucu) async {
  final Object govde;
  switch ((istek.method, istek.uri.path)) {
    case ('GET', '/baslangic'):
      govde = sunucu.baslangic.json;
    case ('POST', '/senkron'):
      final j = jsonDecode(await utf8.decoder.bind(istek).join());
      final yanit =
          sunucu.senkronize([for (final i in j['islemler']) Islem.jsondan(i)]);
      stdout.writeln('senkron: gonderilen ${yanit.gonderilen}, tekrar ${yanit.tekrar}, '
          'kayitta ${yanit.kayit.length} islem');
      govde = yanit.jsona();
    default:
      istek.response.statusCode = HttpStatus.notFound;
      await istek.response.close();
      return;
  }
  istek.response.headers.contentType = ContentType.json;
  istek.response.add(utf8.encode(jsonEncode(govde)));
  await istek.response.close();
}
