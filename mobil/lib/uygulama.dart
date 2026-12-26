/// Uygulamanın durumu. Modül, yerel veri tabanı, sunucu ve işletim sistemini
/// birbirine bağlar. İş kuralı içermez, her karar modülden gelir.
library;

import 'dart:async';
import 'dart:convert';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:senkron_modul/senkron_modul.dart';

import 'sunucu_istemcisi.dart';
import 'veritabani.dart';

/// Son senkronizasyon denemesinin ekranda gösterilecek sonucu.
class SenkronBildirimi {
  final String? kod;
  final SenkronSonucu? sonuc;
  const SenkronBildirimi.red(String this.kod) : sonuc = null;
  const SenkronBildirimi.tamam(SenkronSonucu this.sonuc) : kod = null;
}

class Uygulama extends ChangeNotifier with WidgetsBindingObserver {
  final VeriTabani _vt;
  Uygulama._(this._vt);

  Cihaz? cihaz;
  String? sunucuAdresi;

  // İşletim sisteminden okunan değerler.
  String gercekAg = Ag.wifi;
  int gercekPil = 100;

  // Deneme panelindeki değerler. null ise işletim sistemininki geçerlidir.
  String? denemeAg;
  int? denemePil;
  bool yanitKaybi = false;
  bool kapanma = false;

  bool senkronSuruyor = false;
  SenkronBildirimi? senkronBildirimi;

  /// Geri alınan işlemler ve kodları. Kullanıcı kapatana kadar birikir.
  List<(Islem, String)> geriAlinanlar = const [];

  Timer? _otomatikDeneme;
  Timer? _geriSayim;

  static num get _simdi => DateTime.now().millisecondsSinceEpoch / 1000;

  // ---- Açılış ----

  static Future<Uygulama> ac() async {
    final u = Uygulama._(await VeriTabani.ac());
    final satir = await u._vt.cihazSatiri();
    u.sunucuAdresi = satir['sunucu'] as String?;
    u.denemeAg = satir['deneme_ag'] as String?;
    u.denemePil = satir['deneme_pil'] as int?;
    await u._sistemiIzle();
    final id = satir['cihaz_id'] as String?;
    if (id != null) {
      final b = Baslangic.jsondan(jsonDecode(satir['baslangic'] as String));
      u.cihaz = Cihaz(id, b,
          veri: await u._vt.veriOku(), ag: u._gecerliAg, pil: u._gecerliPil);
      unawaited(u._acilistaGonder());
    }
    WidgetsBinding.instance.addObserver(u);
    return u;
  }

  /// Bağlantı uygulama kapalıyken dönmüş olabilir: bekleyen işlem varsa
  /// açılışta kendiliğinden gönderilir. Önce başlangıç verisi yenilenir.
  Future<void> _acilistaGonder() async {
    await baslangicYenile();
    if (cihaz!.bekleyen.isNotEmpty && cihaz!.ag != Ag.yok) {
      await senkronEt(otomatik: true);
    }
  }

  final _pil = Battery();

  Future<void> _pilOku() async {
    try {
      gercekPil = await _pil.batteryLevel;
    } on Exception {
      // Pili okunamayan cihazda son değer kalır.
    }
    _agVePilGuncelle();
  }

  Future<void> _sistemiIzle() async {
    void agOku(List<ConnectivityResult> baglantilar) {
      gercekAg = baglantilar.every((b) => b == ConnectivityResult.none)
          ? Ag.yok
          : baglantilar.contains(ConnectivityResult.mobile) &&
                  !baglantilar.contains(ConnectivityResult.wifi)
              ? Ag.mobil
              : Ag.wifi;
      _agVePilGuncelle();
    }

    await _pilOku();
    agOku(await Connectivity().checkConnectivity());
    Connectivity().onConnectivityChanged.listen(agOku);
    // Pil yüzdesi için sistem olayı yok: ekranda dakikada bir yenilenir, her
    // senkronizasyondan önce de yeniden okunur.
    Timer.periodic(const Duration(minutes: 1), (_) => _pilOku());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(baslangicYenile());
  }

  // ---- İlk kurulum ----

  /// Başlangıç verisini alır. Cihaz seçilene kadar hiçbir şey saklanmaz.
  Future<Baslangic> sunucuyaBaglan(String giris) async {
    final adres = SunucuIstemcisi.adresiTamamla(giris);
    final b = await SunucuIstemcisi(adres).baslangic();
    sunucuAdresi = adres;
    return b;
  }

  Future<void> cihazSec(String id, Baslangic b) async {
    await _vt.cihazGuncelle({
      'cihaz_id': id,
      'sunucu': sunucuAdresi,
      'baslangic': jsonEncode(b.json),
    });
    cihaz = Cihaz(id, b, ag: _gecerliAg, pil: _gecerliPil);
    notifyListeners();
  }

  /// Başlangıç dosyası sunucuda değişmişse yeni değerleri alır. Bağlantı yoksa
  /// saklanan veriyle devam edilir.
  Future<bool> baslangicYenile() async {
    final c = cihaz;
    if (c == null || c.ag == Ag.yok) return false;
    try {
      final b = await SunucuIstemcisi(sunucuAdresi!).baslangic();
      if (!b.cihazlar.containsKey(c.id)) return false;
      await _vt.baslangicYaz(b);
      c.baslangic = b;
      notifyListeners();
      return true;
    } on Exception {
      return false;
    }
  }

  Future<bool> sunucuDegistir(String giris) async {
    try {
      sunucuAdresi = SunucuIstemcisi.adresiTamamla(giris);
    } on FormatException {
      return false;
    }
    await _vt.cihazGuncelle({'sunucu': sunucuAdresi});
    notifyListeners();
    return baslangicYenile();
  }

  // ---- Ağ ve pil ----

  String get _gecerliAg => denemeAg ?? gercekAg;
  int get _gecerliPil => denemePil ?? gercekPil;

  void _agVePilGuncelle() {
    final c = cihaz;
    if (c != null) {
      final oncekiAg = c.ag;
      c.ag = _gecerliAg;
      c.pil = _gecerliPil;
      if (oncekiAg == Ag.yok && c.ag != Ag.yok) {
        unawaited(senkronEt(otomatik: true));
      }
    }
    notifyListeners();
  }

  /// K10: ağ ve pil cihaza aittir, uygulama kapanınca değişmez. Bu yüzden elle
  /// girilen değerler de saklanır.
  Future<void> denemeDegerleri({required String? ag, required int? pil}) async {
    denemeAg = ag;
    denemePil = pil;
    _agVePilGuncelle();
    await _vt.cihazGuncelle({'deneme_ag': ag, 'deneme_pil': pil});
  }

  void tetikleyiciler({bool? yanitKaybi, bool? kapanma}) {
    this.yanitKaybi = yanitKaybi ?? this.yanitKaybi;
    this.kapanma = kapanma ?? this.kapanma;
    notifyListeners();
  }

  // ---- İşlem ----

  // Yazımlar sıraya girer: art arda iki işlem aynı saati ve sayacı alamaz.
  Future<void> _sira = Future.value();

  Future<T> _siraya<T>(Future<T> Function() is_) {
    final sonuc = _sira.then((_) => is_());
    _sira = sonuc.then((_) {}, onError: (_) {});
    return sonuc;
  }

  Future<Sonuc<Islem>> islemYap(IslemIstegi istek) => _siraya(() async {
        final c = cihaz!;
        final hazir = c.islemHazirla(istek);
        if (hazir.kod != null) return Sonuc.red(hazir.kod!);
        // Önce veri tabanı, sonra bellek. Yazım yarım kalırsa ikisi de değişmez.
        await _vt.islemYaz(hazir.deger!, kapanma: kapanma);
        c.islemKaydet(hazir.deger!);
        notifyListeners();
        return Sonuc.tamam(hazir.deger!.islem);
      });

  // ---- Senkronizasyon ----

  Future<void> senkronEt({bool otomatik = false}) async {
    final c = cihaz;
    if (c == null || senkronSuruyor) return;
    senkronSuruyor = true;
    _otomatikDeneme?.cancel();
    notifyListeners();
    await _pilOku();
    final b = await _senkron(c);
    senkronSuruyor = false;
    senkronBildirimi = b;
    if (b.sonuc != null) {
      final islemler = {for (final i in c.veri.bilinen) i.islemId: i};
      geriAlinanlar = [
        ...geriAlinanlar,
        for (final g in b.sonuc!.geriAlinanlar) (islemler[g.islemId]!, g.kod!)
      ];
      unawaited(baslangicYenile());
    }
    _otomatikSurdur(c, otomatik, b.kod);
    _geriSayimBaslat();
    notifyListeners();
  }

  Future<SenkronBildirimi> _senkron(Cihaz c) async {
    final hazir = c.senkronHazirla(_simdi);
    if (hazir.kod != null) return SenkronBildirimi.red(hazir.kod!);
    final gonderilenler = hazir.deger!;
    SenkronBildirimi agHatasi(String kod) {
      c.agHatasi(_simdi);
      return SenkronBildirimi.red(kod);
    }

    final SenkronYaniti yanit;
    try {
      yanit = await SunucuIstemcisi(sunucuAdresi!).senkronize(gonderilenler);
    } on SunucuyaUlasilamadi {
      return agHatasi(Kod.baglantiYok);
    } on YanitAlinamadi {
      return agHatasi(Kod.yanitKaybi);
    }
    if (yanitKaybi) {
      // Deneme paneli: istek sunucuya gitti, gelen yanıt işlenmeden atılır.
      yanitKaybi = false;
      return agHatasi(Kod.yanitKaybi);
    }
    try {
      return await _siraya(() async {
        final sonuc = c.yanitHazirla(gonderilenler, yanit);
        await _vt.senkronYaz(sonuc.yeniVeri);
        c.yanitKaydet(sonuc);
        return SenkronBildirimi.tamam(sonuc);
      });
    } on Exception {
      // Yanıt veri tabanına yazılamadı: cihazda hiçbir şey değişmedi, yani
      // yanıt hiç alınmamış gibidir.
      return agHatasi(Kod.yanitKaybi);
    }
  }

  /// Bağlantı geri geldiğinde veya açılışta başlayan deneme, modülün verdiği
  /// sonraki deneme zamanında kendiliğinden sürer. Düğmeyle başlatılan deneme tekrarlanmaz.
  void _otomatikSurdur(Cihaz c, bool otomatik, String? kod) {
    const surdurulen = {Kod.erkenDeneme, Kod.baglantiYok, Kod.yanitKaybi};
    if (!otomatik || !surdurulen.contains(kod) || c.ag == Ag.yok) return;
    final kalan = Duration(milliseconds: ((c.sonrakiDeneme - _simdi) * 1000).ceil() + 50);
    _otomatikDeneme = Timer(kalan, () {
      if (c.ag != Ag.yok) unawaited(senkronEt(otomatik: true));
    });
  }

  /// Sonraki denemeye kalan saniye, beklenmiyorsa 0.
  int get kalanBekleme {
    final kalan = ((cihaz?.sonrakiDeneme ?? 0) - _simdi).ceil();
    return kalan > 0 ? kalan : 0;
  }

  void _geriSayimBaslat() {
    _geriSayim?.cancel();
    if (kalanBekleme == 0) return;
    _geriSayim = Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (kalanBekleme == 0) t.cancel();
      notifyListeners();
    });
  }

  void bildirimiKapat() {
    senkronBildirimi = null;
    notifyListeners();
  }

  void geriAlinanlariKapat() {
    geriAlinanlar = const [];
    notifyListeners();
  }

  // ---- Görünüm ----

  Durum get durum => cihaz!.yerelGorunum.durum;

  /// Cihazın bildiği bütün işlemler, en yenisi başta.
  List<KayitSatiri> get kayitlar => cihaz!.kayitlar.reversed.toList();
}
