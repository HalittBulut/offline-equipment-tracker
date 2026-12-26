/// Sunucunun iki uç noktasına istek atar.
library;

import 'dart:convert';
import 'dart:io';

import 'package:senkron_modul/senkron_modul.dart';

/// Sunucuya hiç ulaşılamadı, istek gitmedi: BAGLANTI_YOK sayılır.
class SunucuyaUlasilamadi implements Exception {}

/// İstek gitti ama kullanılabilir bir yanıt gelmedi: YANIT_KAYBI sayılır.
class YanitAlinamadi implements Exception {}

class SunucuIstemcisi {
  final Uri _adres;
  SunucuIstemcisi(String adres) : _adres = Uri.parse(adres);

  /// "192.168.1.5" gibi kısa girişi tam adrese çevirir.
  static String adresiTamamla(String giris) {
    var a = giris.trim();
    if (!a.contains('://')) a = 'http://$a';
    final u = Uri.parse(a);
    return u.hasPort ? a : u.replace(port: 8080).toString();
  }

  Future<Baslangic> baslangic() => _istek('GET', 'baslangic', Baslangic.jsondan);

  Future<SenkronYaniti> senkronize(List<Islem> islemler) =>
      _istek('POST', 'senkron', SenkronYaniti.jsondan, {
        'islemler': [for (final i in islemler) i.jsona()]
      });

  // Hatalar türüne bakılmadan yakalanır: geçersiz adres veya beklenmeyen
  // biçimde bir yanıt da uygulamayı düşürmemeli.
  Future<T> _istek<T>(
      String yontem, String yol, T Function(Map<String, dynamic>) coz,
      [Object? govde]) async {
    final istemci = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final HttpClientRequest istek;
      try {
        istek = await istemci.openUrl(yontem, _adres.resolve('/$yol'));
      } catch (_) {
        throw SunucuyaUlasilamadi();
      }
      try {
        if (govde != null) {
          istek.headers.contentType = ContentType.json;
          istek.add(utf8.encode(jsonEncode(govde)));
        }
        final yanit = await istek.close().timeout(_sure);
        final metin = await utf8.decoder.bind(yanit).join().timeout(_sure);
        if (yanit.statusCode != HttpStatus.ok) throw YanitAlinamadi();
        return coz(jsonDecode(metin));
      } catch (_) {
        throw YanitAlinamadi();
      }
    } finally {
      istemci.close(force: true);
    }
  }

  static const _sure = Duration(seconds: 8);
}
