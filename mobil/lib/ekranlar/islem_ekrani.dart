import 'package:flutter/material.dart';
import 'package:senkron_modul/senkron_modul.dart';

import '../bilesenler/qr_okuyucu.dart';
import '../metinler.dart';
import '../tema.dart';
import '../uygulama.dart';

/// Dört işlem türü tek ekranda.
///
/// Ödünç: kullanıcıya dokunulur, QR okutulur (sıra fark etmez), ikisi tamam
/// olunca işlem kaydedilir. İade: yalnızca QR okutulur. Onay penceresi yoktur.
class IslemEkrani extends StatefulWidget {
  final Uygulama u;
  const IslemEkrani(this.u, {super.key});

  @override
  State<IslemEkrani> createState() => _IslemEkraniState();
}

class _IslemEkraniState extends State<IslemEkrani> {
  // Tür değişince veya ekran dönünce kamera kapanıp açılmaz, aynısı taşınır.
  // Eskisi kapanmadan ikinci kamera açılamıyor.
  final _okuyucu = GlobalKey();

  String _tur = Tur.odunc;
  String? _qr;
  String? _kullanici;
  String? _malzeme;
  int _adet = 1;

  Sonuc<Islem>? _son;
  String? _hata;

  Uygulama get u => widget.u;
  Baslangic get b => u.cihaz!.baslangic;

  bool get _qrli => _tur == Tur.odunc || _tur == Tur.iade;
  String get _seciliMalzeme => b.malzemeler.containsKey(_malzeme)
      ? _malzeme!
      : b.malzemeler.keys.firstOrNull ?? '';

  void _turSec(String tur) => setState(() {
        _tur = tur;
        _qr = null;
        _kullanici = null;
        _adet = 1;
        _son = null;
        _hata = null;
      });

  void _qrOkundu(String metin) {
    // Ödünçte geçerli bir kod kullanıcı seçilene kadar bekler. Geçersiz kod
    // beklemeden modüle verilir, hata kodu hemen görünür.
    if (_tur == Tur.odunc && _kullanici == null && qrCoz(metin) != null) {
      setState(() {
        _qr = metin;
        _son = null;
      });
      return;
    }
    _qr = metin;
    _kaydet();
  }

  void _kullaniciSec(String id) {
    setState(() => _kullanici = _kullanici == id ? null : id);
    if (_tur == Tur.odunc && _qr != null && _kullanici != null) _kaydet();
  }

  Future<void> _kaydet() async {
    final istek = _qrli
        ? IslemIstegi(
            tur: _tur, qr: _qr, kullanici: _tur == Tur.odunc ? _kullanici : null)
        : IslemIstegi(
            tur: _tur, malzeme: _seciliMalzeme, adet: _adet, kullanici: _kullanici);
    Sonuc<Islem>? sonuc;
    String? hata;
    try {
      sonuc = await u.islemYap(istek);
    } on Exception {
      hata = 'İşlem veri tabanına yazılamadı ve kaydedilmedi.';
    }
    if (!mounted) return;
    setState(() {
      _son = sonuc;
      _hata = hata;
      _qr = null;
      if (sonuc?.kod == null && hata == null) {
        _kullanici = null;
        _adet = 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final yatay = k.maxWidth > k.maxHeight * 1.15;
        final turler = SegmentedButton<String>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 46),
              backgroundColor: Colors.white,
              selectedBackgroundColor: Renk.vurgu,
              selectedForegroundColor: Colors.white,
              side: const BorderSide(color: Renk.cizgi),
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          segments: [
            for (final t in turAdlari.entries)
              ButtonSegment(
                  value: t.key,
                  label: FittedBox(
                      child: Text(t.value,
                          style: const TextStyle(fontWeight: FontWeight.w600))))
          ],
          selected: {_tur},
          onSelectionChanged: (s) => _turSec(s.single),
        );

        final ust = _qrli
            ? QrOkuyucu(
                key: _okuyucu,
                tur: _tur,
                yonerge: _tur == Tur.iade
                    ? 'İade edilen ekipmanı okutun'
                    : _kullanici == null
                        ? 'Ekipmanı okutun, kullanıcıyı seçin'
                        : 'Ekipmanı okutun',
                okundu: _qrOkundu)
            : _malzemeSecimi();
        final alt = _tur == Tur.iade ? _oduncteListesi() : _kullaniciSecimi();

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            SizedBox(width: double.infinity, child: turler),
            const SizedBox(height: 10),
            Expanded(
              child: yatay
                  ? Row(children: [
                      Expanded(child: ust),
                      const SizedBox(width: 12),
                      Expanded(child: alt),
                    ])
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(flex: 6, child: ust),
                      const SizedBox(height: 10),
                      Expanded(flex: 5, child: alt),
                    ]),
            ),
            if (!_qrli) ...[
              const SizedBox(height: 10),
              _adetVeKaydet(),
            ],
            const SizedBox(height: 10),
            _sonuc(),
          ]),
        );
      });

  Widget _kullaniciSecimi() {
    final durum = u.durum;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const BolumBasligi('Kullanıcı'),
      Expanded(
        child: GridView.builder(
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisExtent: 56,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8),
          itemCount: b.kullanicilar.length,
          itemBuilder: (_, n) {
            final k = b.kullanicilar.values.elementAt(n);
            return _Secenek(
              secili: _kullanici == k.id,
              onTap: () => _kullaniciSec(k.id),
              baslik: k.ad,
              alt: '${durum.eldekiEkipman(k.id)} / ${b.oduncSiniri(k.id)} ekipman',
            );
          },
        ),
      ),
    ]);
  }

  Widget _oduncteListesi() {
    final odunctekiler =
        u.durum.ekipmanlar.entries.where((e) => e.value != null).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const BolumBasligi('Ödünçteki ekipmanlar'),
      Expanded(
        child: odunctekiler.isEmpty
            ? const Text('Bu cihazın bildiği ödünçte ekipman yok.')
            : ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: odunctekiler.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, n) {
                  final e = odunctekiler[n];
                  return Kutu(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Row(children: [
                      Text(e.key, style: kodYazisi),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(b.ekipmanlar[e.key]!.ad,
                              overflow: TextOverflow.ellipsis)),
                      Text(b.kullanicilar[e.value]?.ad ?? e.value!,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ]),
                  );
                }),
      ),
    ]);
  }

  Widget _malzemeSecimi() {
    final stok = u.durum.stok;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const BolumBasligi('Malzeme'),
      Expanded(
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: b.malzemeler.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, n) {
            final m = b.malzemeler.values.elementAt(n);
            return SizedBox(
              height: 60,
              child: _Secenek(
                secili: _seciliMalzeme == m.id,
                onTap: () => setState(() => _malzeme = m.id),
                baslik: m.ad,
                alt: m.id,
                sag: '${stok[m.id]}',
              ),
            );
          },
        ),
      ),
    ]);
  }

  /// Adet burada sınırlanmaz: 1'den küçük değeri modül reddeder.
  Widget _adetVeKaydet() => Row(children: [
        IconButton.outlined(
            onPressed: () => setState(() => _adet--),
            tooltip: 'Azalt',
            icon: const Icon(Icons.remove)),
        SizedBox(
            width: 52,
            child: Text('$_adet',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
        IconButton.outlined(
            onPressed: () => setState(() => _adet++),
            tooltip: 'Artır',
            icon: const Icon(Icons.add)),
        const SizedBox(width: 12),
        Expanded(
            child: FilledButton(
                onPressed: _kaydet,
                child: Text('$_adet adet ${_tur == Tur.tuket ? 'tüket' : 'ekle'}'))),
      ]);

  /// Son işlemin sonucu. Kayıt senkronize edilince aynı yerde YEREL'den KABUL'e
  /// veya RED'e döner.
  Widget _sonuc() {
    final islem = _son?.deger;
    final kod = _son?.kod;
    final okunan = _tur == Tur.odunc && _qr != null ? qrCoz(_qr!) : null;
    final (
      Color zemin,
      Color yazi,
      IconData simge,
      String baslik,
      String alt,
    ) = switch ((islem, kod, _hata)) {
      _ when okunan != null => (
          const Color(0xFFD3E8ED),
          Renk.koyu,
          Icons.qr_code_2,
          '$okunan  ${b.ekipmanlar[okunan]?.ad ?? ''}',
          'Okundu. Şimdi kullanıcıyı seçin.'
        ),
      (final i?, _, _) => () {
          final kayit = u.cihaz!.kayitlar
              .where((k) => k.islem.islemId == i.islemId)
              .firstOrNull;
          final durum = kayit?.durum ?? IslemDurumu.yerel;
          final g = durumGorunumu(durum);
          return (
            g.zemin,
            g.yazi,
            g.simge,
            '${i.islemId}  ${islemOzeti(b, i)}',
            '$durum. ${g.aciklama}${kayit?.kod == null ? '' : ': ${kayit!.kod}'}',
          );
        }(),
      (_, final k?, _) => (
          Renk.redZemin,
          Renk.red,
          Icons.block,
          k,
          '${kodAciklamasi(k)} İşlem kaydedilmedi.'
        ),
      (_, _, final h?) => (Renk.redZemin, Renk.red, Icons.error, 'Kaydedilemedi', h),
      _ => (
          Colors.white,
          Renk.ikincil,
          turSimgeleri[_tur]!,
          turAdlari[_tur]!,
          'Son işlemin sonucu burada görünür.'
        ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: zemin,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: zemin == Colors.white ? Renk.cizgi : zemin)),
        child: Row(children: [
          Icon(simge, color: yazi, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(baslik,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: yazi, fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(alt, style: TextStyle(color: yazi, fontSize: 13)),
                ]),
          ),
          if (okunan != null)
            IconButton(
                onPressed: () => setState(() => _qr = null),
                tooltip: 'Okunan ekipmanı bırak',
                icon: const Icon(Icons.close, size: 20)),
        ]),
      ),
    );
  }
}

/// Listeden seçilen öğe: kullanıcı veya malzeme.
class _Secenek extends StatelessWidget {
  final bool secili;
  final VoidCallback onTap;
  final String baslik, alt;
  final String? sag;
  const _Secenek(
      {required this.secili,
      required this.onTap,
      required this.baslik,
      required this.alt,
      this.sag});

  @override
  Widget build(BuildContext context) {
    final yazi = secili ? Colors.white : Renk.metin;
    return Semantics(
      selected: secili,
      child: Material(
        color: secili ? Renk.vurgu : Colors.white,
        shape: RoundedRectangleBorder(
            side: BorderSide(color: secili ? Renk.vurgu : Renk.cizgi),
            borderRadius: BorderRadius.circular(10)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(baslik,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: yazi, fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(alt,
                          style: TextStyle(
                              color: secili ? Colors.white : Renk.ikincil, fontSize: 12)),
                    ]),
              ),
              if (sag != null)
                Text(sag!,
                    style: TextStyle(
                        color: yazi, fontSize: 22, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}
