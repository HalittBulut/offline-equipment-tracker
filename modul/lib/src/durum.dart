/// K3 (toplam sıra), K4 (işlem kuralları) ve K5 (yeniden oynatma).
library;

import 'baslangic.dart';
import 'islem.dart';
import 'kodlar.dart';

/// Ekipmanların kimde olduğu ve malzeme stokları.
class Durum {
  final Baslangic _b;

  /// ekipman -> kullanıcı, boştaysa null
  final Map<String, String?> ekipmanlar;

  /// malzeme -> kalan adet
  final Map<String, int> stok;

  /// Başlangıç durumu: tüm ekipmanlar boşta, stoklar dosyadaki gibi.
  Durum.baslangic(this._b)
      : ekipmanlar = {for (final id in _b.ekipmanlar.keys) id: null},
        stok = {for (final m in _b.malzemeler.values) m.id: m.stok};

  int eldekiEkipman(String kullanici) =>
      ekipmanlar.values.where((k) => k == kullanici).length;

  /// K4: ilk başarısız adımın kodu, işlem geçerliyse null. Durumu değiştirmez.
  String? denetle(Islem i) {
    switch (i.tur) {
      case Tur.odunc:
        if (!ekipmanlar.containsKey(i.ekipman) ||
            !_b.kullanicilar.containsKey(i.kullanici)) {
          return Kod.bulunamadi;
        }
        if (ekipmanlar[i.ekipman] != null) return Kod.zatenOduncte;
        if (eldekiEkipman(i.kullanici!) >= _b.oduncSiniri(i.kullanici!)) {
          return Kod.limitAsimi;
        }
      case Tur.iade:
        if (!ekipmanlar.containsKey(i.ekipman)) return Kod.bulunamadi;
        if (ekipmanlar[i.ekipman] == null) return Kod.oduncteDegil;
      case Tur.tuket:
        if (!stok.containsKey(i.malzeme)) return Kod.bulunamadi;
        if (stok[i.malzeme]! < i.adet!) return Kod.stokYetersiz;
      case Tur.stokEkle:
        if (!stok.containsKey(i.malzeme)) return Kod.bulunamadi;
    }
    return null;
  }

  /// İşlemi denetler, geçerliyse uygular. Reddedilen işlem durumu değiştirmez.
  String? uygula(Islem i) {
    final kod = denetle(i);
    if (kod != null) return kod;
    switch (i.tur) {
      case Tur.odunc:
        ekipmanlar[i.ekipman!] = i.kullanici;
      case Tur.iade:
        ekipmanlar[i.ekipman!] = null;
      case Tur.tuket:
        stok[i.malzeme!] = stok[i.malzeme]! - i.adet!;
      case Tur.stokEkle:
        stok[i.malzeme!] = stok[i.malzeme]! + i.adet!;
    }
    return null;
  }
}

/// K3: önce küçük saat, eşitse küçük cihaz numarası. Yeni bir liste döner.
List<Islem> toplamSira(Baslangic b, Iterable<Islem> islemler) {
  int no(Islem i) => b.cihazlar[i.cihaz]?.no ?? 0;
  return islemler.toList()
    ..sort((x, y) =>
        x.saat != y.saat ? x.saat.compareTo(y.saat) : no(x).compareTo(no(y)));
}

/// Yeniden oynatmanın sonucu.
class Oynatma {
  final Durum durum;

  /// Toplam sıradaki işlemler.
  final List<Islem> sirali;

  /// islem_id -> sonuç
  final Map<String, IslemSonucu> sonuclar;
  Oynatma(this.durum, this.sirali, this.sonuclar);
}

/// K5: başlangıç durumundan başlar, işlemleri toplam sırayla tek tek uygular.
Oynatma oynat(Baslangic b, Iterable<Islem> islemler) {
  final durum = Durum.baslangic(b);
  final sirali = toplamSira(b, islemler);
  final sonuclar = {
    for (final i in sirali) i.islemId: IslemSonucu(i.islemId, durum.uygula(i))
  };
  return Oynatma(durum, sirali, sonuclar);
}
