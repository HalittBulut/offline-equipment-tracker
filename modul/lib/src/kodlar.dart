/// Hata kodları (K1, K4, K7-K11).
abstract final class Kod {
  static const bulunamadi = 'BULUNAMADI';
  static const gecersizDeger = 'GECERSIZ_DEGER';
  static const zamanGeri = 'ZAMAN_GERI';
  static const zatenOduncte = 'ZATEN_ODUNCTE';
  static const limitAsimi = 'LIMIT_ASIMI';
  static const oduncteDegil = 'ODUNCTE_DEGIL';
  static const stokYetersiz = 'STOK_YETERSIZ';
  static const qrGecersiz = 'QR_GECERSIZ';
  static const cihazKapali = 'CIHAZ_KAPALI';
  static const uygulamaKapandi = 'UYGULAMA_KAPANDI';
  static const erkenDeneme = 'ERKEN_DENEME';
  static const baglantiYok = 'BAGLANTI_YOK';
  static const pilDusuk = 'PIL_DUSUK';
  static const yanitKaybi = 'YANIT_KAYBI';
}

/// İşlem türleri.
abstract final class Tur {
  static const odunc = 'ODUNC';
  static const iade = 'IADE';
  static const tuket = 'TUKET';
  static const stokEkle = 'STOK_EKLE';
}

/// Ağ türleri (K8).
abstract final class Ag {
  static const wifi = 'WIFI';
  static const mobil = 'MOBIL';
  static const yok = 'YOK';
}

/// İşlem durumları.
abstract final class IslemDurumu {
  static const yerel = 'YEREL';
  static const kabul = 'KABUL';
  static const red = 'RED';
}
