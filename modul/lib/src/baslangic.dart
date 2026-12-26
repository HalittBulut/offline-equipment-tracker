/// Başlangıç dosyası (Bölüm 3 ve 5). Hiçbir değer koda sabit yazılmaz.
library;

class Ayarlar {
  final num pilEsigi;
  final int mobilPaket;
  final num ilkBeklemeSn;
  final num enFazlaBeklemeSn;

  Ayarlar.jsondan(Map<String, dynamic> j)
      : pilEsigi = j['pil_esigi'],
        mobilPaket = j['mobil_paket'],
        ilkBeklemeSn = j['ilk_bekleme_sn'],
        enFazlaBeklemeSn = j['en_fazla_bekleme_sn'];
}

class Kullanici {
  final String id, ad, rol;
  Kullanici.jsondan(Map<String, dynamic> j)
      : id = j['id'],
        ad = j['ad'],
        rol = j['rol'];
}

class Ekipman {
  final String id, ad;
  Ekipman.jsondan(Map<String, dynamic> j)
      : id = j['id'],
        ad = j['ad'];
}

class Malzeme {
  final String id, ad;
  final int stok;
  Malzeme.jsondan(Map<String, dynamic> j)
      : id = j['id'],
        ad = j['ad'],
        stok = j['stok'];
}

class CihazTanimi {
  final String id, ad;
  final int no;
  CihazTanimi.jsondan(Map<String, dynamic> j)
      : id = j['id'],
        no = j['no'],
        ad = j['ad'];
}

/// Her listenin sırası dosyadaki sıradır (Dart Map'i ekleme sırasını korur).
class Baslangic {
  /// Dosyanın okunduğu hâli. Sunucu bunu aynen verir, uygulama aynen saklar.
  final Map<String, dynamic> json;

  final Ayarlar ayarlar;

  /// rol adı -> en_fazla_ekipman
  final Map<String, int> roller;
  final Map<String, Kullanici> kullanicilar;
  final Map<String, Ekipman> ekipmanlar;
  final Map<String, Malzeme> malzemeler;
  final Map<String, CihazTanimi> cihazlar;

  Baslangic.jsondan(this.json)
      : ayarlar = Ayarlar.jsondan(json['ayarlar']),
        roller = {
          for (final r in (json['roller'] as Map<String, dynamic>).entries)
            r.key: r.value['en_fazla_ekipman'] as int
        },
        kullanicilar = {
          for (final k in json['kullanicilar']) k['id']: Kullanici.jsondan(k)
        },
        ekipmanlar = {
          for (final e in json['ekipmanlar']) e['id']: Ekipman.jsondan(e)
        },
        malzemeler = {
          for (final m in json['malzemeler']) m['id']: Malzeme.jsondan(m)
        },
        cihazlar = {
          for (final c in json['cihazlar']) c['id']: CihazTanimi.jsondan(c)
        };

  /// Kullanıcının rolünün ödünç sınırı. Rol dosyada tanımlı değilse 0.
  int oduncSiniri(String kullaniciId) =>
      roller[kullanicilar[kullaniciId]!.rol] ?? 0;
}
