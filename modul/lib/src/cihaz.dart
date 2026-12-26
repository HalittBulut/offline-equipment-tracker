/// Cihaz tarafı: yerel görünüm (K6), senkronizasyon kararları (K7, K8),
/// yaşam döngüsü (K10) ve doğrulama sırası (K11).
///
/// Değişiklikler iki adımlıdır: "hazirla" yalnızca hesaplar ve ne yazılacağını
/// döner, "kaydet" belleğe geçirir. Mobil uygulama iki adımın arasında veri
/// tabanına tek bir atomik yazım yapar. Yazım yarım kalırsa hiçbir şey değişmez.
library;

import 'dart:math';

import 'baslangic.dart';
import 'durum.dart';
import 'islem.dart';
import 'kodlar.dart';
import 'qr.dart';
import 'sunucu.dart';

/// Yerel veri tabanında tutulan, kapanınca korunan veriler (K10).
class KaliciVeri {
  final List<Islem> bekleyen;
  final List<Islem> bilinen;
  final int saat;
  final int sayac;
  const KaliciVeri(
      {this.bekleyen = const [],
      this.bilinen = const [],
      this.saat = 0,
      this.sayac = 0});
}

/// Reddedilirse [kod], geçerse [deger] doludur.
class Sonuc<T> {
  final String? kod;
  final T? deger;
  const Sonuc.red(String this.kod) : deger = null;
  const Sonuc.tamam(T this.deger) : kod = null;
}

/// Denetimden geçmiş, yazılmayı bekleyen işlem. Saat ve sayaç işlemle birlikte
/// tek yazımda kaydedilmelidir.
class YeniIslem {
  final Islem islem;
  final int saat;
  final int sayac;
  const YeniIslem(this.islem, this.saat, this.sayac);
}

/// Başarılı senkronizasyonun sonucu ve yazılacak yeni kalıcı veri.
class SenkronSonucu {
  final int gonderilen, tekrar, alinan, saat, kalan;
  final List<IslemSonucu> sonuclar, degisenler, geriAlinanlar;
  final KaliciVeri yeniVeri;
  SenkronSonucu(
      {required this.gonderilen,
      required this.tekrar,
      required this.alinan,
      required this.sonuclar,
      required this.degisenler,
      required this.geriAlinanlar,
      required this.yeniVeri})
      : saat = yeniVeri.saat,
        kalan = yeniVeri.bekleyen.length;
}

/// Bir işlem ve cihazın bildiği durumu: YEREL, KABUL veya RED ve kodu.
class KayitSatiri {
  final Islem islem;
  final String durum;
  final String? kod;
  const KayitSatiri(this.islem, this.durum, this.kod);
}

class Cihaz {
  final String id;
  Baslangic _baslangic;
  KaliciVeri _veri;

  bool acik = true;
  String ag;
  num pil;

  // Yalnızca bellekte, kapanınca sıfırlanır (K10).
  int hataSayisi = 0;
  num sonrakiDeneme = 0;

  Oynatma? _gorunum;

  Cihaz(this.id, this._baslangic,
      {KaliciVeri veri = const KaliciVeri(), this.ag = Ag.wifi, this.pil = 100})
      : _veri = veri;

  KaliciVeri get veri => _veri;
  int get saat => _veri.saat;
  List<Islem> get bekleyen => _veri.bekleyen;
  Baslangic get baslangic => _baslangic;

  set baslangic(Baslangic b) {
    _baslangic = b;
    _gorunum = null;
  }

  set _yeniVeri(KaliciVeri v) {
    _veri = v;
    _gorunum = null;
  }

  /// K6: bilinen kayıt ve bekleyen işlemler birlikte oynatılır.
  ///
  /// Yanıt kaybından sonra ağ türü değişirse bir işlem ikisinde birden
  /// bulunabilir. Numaraya göre birleştirildiği için bir kez uygulanır.
  Oynatma get yerelGorunum => _gorunum ??= oynat(
      _baslangic,
      {
        for (final i in _veri.bilinen) i.islemId: i,
        for (final i in _veri.bekleyen) i.islemId: i,
      }.values);

  /// Cihazın bildiği işlemler, toplam sırayla, durumlarıyla birlikte.
  /// Bekleyen işlem YEREL'dir. Diğerlerinin durumu bilinen kayda göre bulunur.
  List<KayitSatiri> get kayitlar {
    final bekleyenNo = {for (final i in _veri.bekleyen) i.islemId};
    final bilinen = oynat(_baslangic, _veri.bilinen).sonuclar;
    return [
      for (final i in yerelGorunum.sirali)
        if (bekleyenNo.contains(i.islemId))
          KayitSatiri(i, IslemDurumu.yerel, null)
        else
          KayitSatiri(i, bilinen[i.islemId]!.durum, bilinen[i.islemId]!.kod)
    ];
  }

  // ---- Yaşam döngüsü (K10) ----

  void kapat() {
    if (!acik) return;
    acik = false;
    _denemeSifirla();
  }

  void ac() => acik = true;

  void _denemeSifirla() {
    hataSayisi = 0;
    sonrakiDeneme = 0;
  }

  // ---- İşlem (K11: islem satırı) ----

  Sonuc<YeniIslem> islemHazirla(IslemIstegi istek) {
    if (!acik) return const Sonuc.red(Kod.cihazKapali);

    final adet = istek.adet;
    if (istek.tur == Tur.tuket || istek.tur == Tur.stokEkle) {
      if (adet is! int || adet < 1) return const Sonuc.red(Kod.gecersizDeger);
    }

    String? ekipman;
    if (istek.tur == Tur.odunc || istek.tur == Tur.iade) {
      ekipman = qrCoz(istek.qr ?? '');
      if (ekipman == null) return const Sonuc.red(Kod.qrGecersiz);
    }

    // K2: saat ve sayaç 1 artar. Cihazın saati bilinen her işlemin saatinden
    // küçük olmadığı için yeni işlem yerel görünümde sıranın sonundadır.
    final yeniSaat = _veri.saat + 1;
    final yeniSayac = _veri.sayac + 1;
    final islem = Islem(
      islemId: '$id-$yeniSayac',
      cihaz: id,
      saat: yeniSaat,
      tur: istek.tur,
      ekipman: ekipman,
      kullanici: istek.kullanici,
      malzeme: istek.malzeme,
      adet: adet is int ? adet : null,
    );
    final kod = yerelGorunum.durum.denetle(islem);
    if (kod != null) return Sonuc.red(kod);
    return Sonuc.tamam(YeniIslem(islem, yeniSaat, yeniSayac));
  }

  void islemKaydet(YeniIslem y) {
    _yeniVeri = KaliciVeri(
        bekleyen: [..._veri.bekleyen, y.islem],
        bilinen: _veri.bilinen,
        saat: y.saat,
        sayac: y.sayac);
  }

  // ---- Senkronizasyon (K7, K8, K11: senkron satırı) ----

  /// Kontrolleri yapar ve gönderilecek işlemleri seçer (K7, 1. adım).
  Sonuc<List<Islem>> senkronHazirla(num simdi) {
    if (!acik) return const Sonuc.red(Kod.cihazKapali);
    if (simdi < sonrakiDeneme) return const Sonuc.red(Kod.erkenDeneme);
    if (ag == Ag.yok) {
      agHatasi(simdi);
      return const Sonuc.red(Kod.baglantiYok);
    }
    if (pil < _baslangic.ayarlar.pilEsigi) {
      return const Sonuc.red(Kod.pilDusuk);
    }
    final bekleyen = _veri.bekleyen;
    return Sonuc.tamam(ag == Ag.mobil
        ? bekleyen.take(_baslangic.ayarlar.mobilPaket).toList()
        : bekleyen);
  }

  /// K8: BAGLANTI_YOK ve YANIT_KAYBI için hata sayısı ve üstel bekleme.
  void agHatasi(num simdi) {
    hataSayisi++;
    final a = _baslangic.ayarlar;
    var bekleme = a.ilkBeklemeSn;
    // Üst sınıra ulaşınca durur, böylece çok hatada sayı taşmaz.
    for (var i = 1; i < hataSayisi && bekleme < a.enFazlaBeklemeSn; i++) {
      bekleme *= 2;
    }
    sonrakiDeneme = simdi + min(bekleme, a.enFazlaBeklemeSn);
  }

  /// K7, 4. adım: yanıttan yeni kalıcı veriyi hesaplar, henüz uygulamaz.
  SenkronSonucu yanitHazirla(List<Islem> gonderilenler, SenkronYaniti yanit) {
    final gonderilenNo = {for (final i in gonderilenler) i.islemId};
    final bilinenNo = {for (final i in _veri.bilinen) i.islemId};

    return SenkronSonucu(
      gonderilen: yanit.gonderilen,
      tekrar: yanit.tekrar,
      alinan: yanit.kayit
          .where((i) => i.cihaz != id && !bilinenNo.contains(i.islemId))
          .length,
      sonuclar: yanit.sonuclar,
      degisenler: yanit.degisenler,
      geriAlinanlar: _geriAlinanlar(yanit),
      yeniVeri: KaliciVeri(
        bekleyen: [
          for (final i in _veri.bekleyen)
            if (!gonderilenNo.contains(i.islemId)) i
        ],
        bilinen: yanit.kayit,
        saat: yanit.kayit.fold(_veri.saat, (s, i) => max(s, i.saat)),
        sayac: _veri.sayac,
      ),
    );
  }

  void yanitKaydet(SenkronSonucu s) {
    _yeniVeri = s.yeniVeri;
    _denemeSifirla();
  }

  /// Kullanıcıya bildirilecek geri alınan işlemler, toplam sırayla: bu
  /// senkronizasyonda geri alınanlar ve cihazın son bildiğinde KABUL iken,
  /// arada başka bir cihazın senkronizasyonuyla geri alınmış olanlar.
  List<IslemSonucu> _geriAlinanlar(SenkronYaniti yanit) {
    final simdi = {for (final s in yanit.geriAlinanlar) s.islemId};
    final eski = oynat(_baslangic, _veri.bilinen).sonuclar;
    return [
      for (final s in oynat(_baslangic, yanit.kayit).sonuclar.values)
        if (!s.kabul &&
            (simdi.contains(s.islemId) || (eski[s.islemId]?.kabul ?? false)))
          s
    ];
  }
}
