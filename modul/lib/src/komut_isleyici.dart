/// Komut dosyasındaki komutları işler. Sunucu ve tüm cihazlar burada
/// birer nesnedir, gerçek ağ ve telefon kullanılmaz.
library;

import 'baslangic.dart';
import 'cihaz.dart';
import 'islem.dart';
import 'kodlar.dart';
import 'sunucu.dart';

class KomutIsleyici {
  final Sunucu sunucu;
  final Map<String, Cihaz> cihazlar;

  /// Simülasyon zamanı (sn), tüm cihazlar için ortak.
  num zaman = 0;
  int _no = 0;

  KomutIsleyici(Baslangic b)
      : sunucu = Sunucu(b),
        cihazlar = {for (final id in b.cihazlar.keys) id: Cihaz(id, b)};

  /// Bir komutu işler, sonuç satırını döner.
  Map<String, dynamic> isle(Map<String, dynamic> k) {
    final sonuc = switch (k['komut']) {
      'zaman' => _zaman(k['saniye']),
      'sorgu' when k['yer'] == 'SUNUCU' => _tamam(_sunucuSorgusu()),
      _ => _cihazKomutu(k),
    };
    return {'no': ++_no, 'komut': k['komut'], ...sonuc};
  }

  static Map<String, dynamic> _red(String kod) => {'durum': 'RED', 'kod': kod};
  static Map<String, dynamic> _tamam([Map<String, dynamic> alanlar = const {}]) =>
      {'durum': 'TAMAM', ...alanlar};

  Map<String, dynamic> _zaman(num saniye) {
    if (saniye < zaman) return _red(Kod.zamanGeri);
    zaman = saniye;
    return _tamam();
  }

  Map<String, dynamic> _cihazKomutu(Map<String, dynamic> k) {
    final cihaz = cihazlar[k['komut'] == 'sorgu' ? k['yer'] : k['cihaz']];
    if (cihaz == null) return _red(Kod.bulunamadi);
    switch (k['komut']) {
      case 'cihaz_durumu':
        cihaz.ag = k['ag'] ?? cihaz.ag;
        cihaz.pil = k['pil'] ?? cihaz.pil;
      case 'kapat':
        cihaz.kapat();
      case 'ac':
        cihaz.ac();
      case 'islem':
        return _islem(cihaz, k);
      case 'senkron':
        return _senkron(cihaz, yanitKaybi: k['yanit_kayip'] == true);
      case 'sorgu':
        return _tamam(_cihazSorgusu(cihaz));
    }
    return _tamam();
  }

  Map<String, dynamic> _islem(Cihaz cihaz, Map<String, dynamic> k) {
    final sonuc = cihaz.islemHazirla(IslemIstegi.jsondan(k));
    if (sonuc.kod != null) return _red(sonuc.kod!);
    // Yazım sırasında kapanma: hazırlanan işlem hiç kaydedilmez (K10).
    if (k['kapanma'] == true) {
      cihaz.kapat();
      return _red(Kod.uygulamaKapandi);
    }
    final yeni = sonuc.deger!;
    cihaz.islemKaydet(yeni);
    return _tamam({'islem_id': yeni.islem.islemId, 'saat': yeni.saat});
  }

  Map<String, dynamic> _senkron(Cihaz cihaz, {required bool yanitKaybi}) {
    final istek = cihaz.senkronHazirla(zaman);
    if (istek.kod != null) return _red(istek.kod!);
    final yanit = sunucu.senkronize(istek.deger!);
    // Yanıt kaybı: sunucu isteği işledi, cihaz yanıtı alamadı (K7).
    if (yanitKaybi) {
      cihaz.agHatasi(zaman);
      return _red(Kod.yanitKaybi);
    }
    final s = cihaz.yanitHazirla(istek.deger!, yanit);
    cihaz.yanitKaydet(s);
    return _tamam({
      'gonderilen': s.gonderilen,
      'tekrar': s.tekrar,
      'alinan': s.alinan,
      'saat': s.saat,
      'kalan': s.kalan,
      'sonuclar': [for (final x in s.sonuclar) x.jsona()],
      'degisenler': [for (final x in s.degisenler) x.jsona()],
    });
  }

  Map<String, dynamic> _cihazSorgusu(Cihaz c) {
    final durum = c.yerelGorunum.durum;
    return {
      'acik': c.acik,
      'saat': c.saat,
      'ekipmanlar': durum.ekipmanlar,
      'stok': durum.stok,
      'bekleyen': [for (final i in c.bekleyen) i.islemId],
      'sonraki_deneme': c.sonrakiDeneme,
    };
  }

  Map<String, dynamic> _sunucuSorgusu() {
    final o = sunucu.oynatma;
    return {
      'ekipmanlar': o.durum.ekipmanlar,
      'stok': o.durum.stok,
      'islemler': [
        for (final i in o.sirali)
          {
            'islem_id': i.islemId,
            'saat': i.saat,
            'durum': o.sonuclar[i.islemId]!.durum,
            if (o.sonuclar[i.islemId]!.kod != null)
              'kod': o.sonuclar[i.islemId]!.kod,
          }
      ],
    };
  }
}
