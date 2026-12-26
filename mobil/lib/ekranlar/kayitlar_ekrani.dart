import 'package:flutter/material.dart';

import '../metinler.dart';
import '../tema.dart';
import '../uygulama.dart';

/// Cihazın bildiği işlemler ve durumları, üstte ekipman ile stok özeti.
class KayitlarEkrani extends StatelessWidget {
  final Uygulama u;
  const KayitlarEkrani(this.u, {super.key});

  @override
  Widget build(BuildContext context) {
    final b = u.cihaz!.baslangic;
    final durum = u.durum;
    final kayitlar = u.kayitlar;
    return ListView(padding: const EdgeInsets.all(12), children: [
      const BolumBasligi('Bu cihazın görünümü'),
      Kutu(
        child: Column(children: [
          for (final e in b.ekipmanlar.values)
            _satir(e.id, e.ad, b.kullanicilar[durum.ekipmanlar[e.id]]?.ad ?? 'Boşta',
                soluk: durum.ekipmanlar[e.id] == null),
          const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider()),
          for (final m in b.malzemeler.values)
            _satir(m.id, m.ad, '${durum.stok[m.id]} adet'),
        ]),
      ),
      const SizedBox(height: 16),
      const BolumBasligi('İşlemler, en yenisi üstte'),
      if (kayitlar.isEmpty) const Text('Henüz işlem yok.'),
      for (final k in kayitlar)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Kutu(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              Icon(turSimgeleri[k.islem.tur], size: 20, color: Renk.ikincil),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(islemOzeti(b, k.islem),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                      '${k.islem.islemId}  saat ${k.islem.saat}'
                      '${k.kod == null ? '' : '  ${k.kod}'}',
                      style: TextStyle(
                          fontSize: 13, color: k.kod == null ? Renk.ikincil : Renk.red)),
                ]),
              ),
              const SizedBox(width: 8),
              DurumEtiketi(k.durum),
            ]),
          ),
        ),
    ]);
  }

  Widget _satir(String id, String ad, String deger, {bool soluk = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 56, child: Text(id, style: kodYazisi, overflow: TextOverflow.ellipsis)),
          Expanded(child: Text(ad, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text(deger,
              style: TextStyle(
                  color: soluk ? Renk.ikincil : Renk.metin,
                  fontWeight: soluk ? FontWeight.w400 : FontWeight.w600)),
        ]),
      );
}
