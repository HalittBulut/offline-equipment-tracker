/// İşlem kaydı ve cihazda yeni işlem isteği.
library;

import 'kodlar.dart';

/// Görevlinin istediği, henüz denetlenmemiş işlem. Ekipman QR metniyle verilir.
class IslemIstegi {
  final String tur;
  final String? qr;
  final String? kullanici;
  final String? malzeme;

  /// Dosyadan tam sayı dışında bir değer de gelebilir, onu K1 denetler.
  final Object? adet;

  const IslemIstegi(
      {required this.tur, this.qr, this.kullanici, this.malzeme, this.adet});

  IslemIstegi.jsondan(Map<String, dynamic> j)
      : tur = j['tur'],
        qr = j['qr'],
        kullanici = j['kullanici'],
        malzeme = j['malzeme'],
        adet = j['adet'];
}

/// Kaydedilmiş işlem. Kaydedildikten sonra hiçbir alanı değişmez.
/// KABUL veya RED olduğu saklanmaz, her zaman yeniden oynatmayla bulunur (K5).
class Islem {
  final String islemId, cihaz, tur;
  final int saat;
  final String? ekipman, kullanici, malzeme;
  final int? adet;

  const Islem({
    required this.islemId,
    required this.cihaz,
    required this.saat,
    required this.tur,
    this.ekipman,
    this.kullanici,
    this.malzeme,
    this.adet,
  });

  Islem.jsondan(Map<String, dynamic> j)
      : islemId = j['islem_id'],
        cihaz = j['cihaz'],
        saat = j['saat'],
        tur = j['tur'],
        ekipman = j['ekipman'],
        kullanici = j['kullanici'],
        malzeme = j['malzeme'],
        adet = j['adet'];

  Map<String, dynamic> jsona() => {
        'islem_id': islemId,
        'cihaz': cihaz,
        'saat': saat,
        'tur': tur,
        if (ekipman != null) 'ekipman': ekipman,
        if (kullanici != null) 'kullanici': kullanici,
        if (malzeme != null) 'malzeme': malzeme,
        if (adet != null) 'adet': adet,
      };
}

/// Bir işlemin yeniden oynatmadaki sonucu. [kod] null ise KABUL, değilse RED.
class IslemSonucu {
  final String islemId;
  final String? kod;
  const IslemSonucu(this.islemId, this.kod);

  bool get kabul => kod == null;
  String get durum => kabul ? IslemDurumu.kabul : IslemDurumu.red;

  IslemSonucu.jsondan(Map<String, dynamic> j)
      : islemId = j['islem_id'],
        kod = j['kod'];

  Map<String, dynamic> jsona() =>
      {'islem_id': islemId, 'durum': durum, if (kod != null) 'kod': kod};
}
