/// Ekranda gösterilen Türkçe karşılıklar. Yalnızca metin, kural yok.
library;

import 'package:flutter/material.dart';
import 'package:senkron_modul/senkron_modul.dart';

import 'tema.dart';

const _kodAciklamalari = {
  Kod.bulunamadi: 'Ekipman, kullanıcı veya malzeme kayıtlı değil.',
  Kod.gecersizDeger: 'Adet 1 veya daha büyük bir tam sayı olmalı.',
  Kod.zatenOduncte: 'Ekipman zaten ödünçte.',
  Kod.limitAsimi: 'Kullanıcı ödünç sınırına ulaşmış.',
  Kod.oduncteDegil: 'Ekipman ödünçte değil, zaten boşta.',
  Kod.stokYetersiz: 'Stok istenen adetten az.',
  Kod.qrGecersiz: 'QR kodu hatalı okundu veya bu sisteme ait değil.',
  Kod.erkenDeneme: 'Önceki ağ hatasından sonra bekleme süresi dolmadı.',
  Kod.baglantiYok: 'Sunucuya bağlanılamadı. İşlemler cihazda bekliyor.',
  Kod.pilDusuk: 'Pil eşiğin altında, senkronizasyon ertelendi.',
  Kod.yanitKaybi: 'İstek gönderildi ama yanıt alınamadı. Sonraki denemede yeniden gönderilecek.',
};

String kodAciklamasi(String kod) => _kodAciklamalari[kod] ?? kod;

const turAdlari = {
  Tur.odunc: 'Ödünç ver',
  Tur.iade: 'İade al',
  Tur.tuket: 'Tüket',
  Tur.stokEkle: 'Stok ekle',
};

const turSimgeleri = {
  Tur.odunc: Icons.north_east,
  Tur.iade: Icons.south_west,
  Tur.tuket: Icons.remove_circle_outline,
  Tur.stokEkle: Icons.add_circle_outline,
};

const agAdlari = {Ag.wifi: 'Wi-Fi', Ag.mobil: 'Mobil', Ag.yok: 'Ağ yok'};

const agSimgeleri = {
  Ag.wifi: Icons.wifi,
  Ag.mobil: Icons.signal_cellular_alt,
  Ag.yok: Icons.wifi_off,
};

/// "Raspberry Pi 5 → Ayşe Kaya", "microSD kart, 2 adet kullanıldı (Ayşe Kaya)"
/// gibi. Tüketim ve stokta kullanıcı seçilmemişse parantez yazılmaz.
String islemOzeti(Baslangic b, Islem i) {
  final ekipman = b.ekipmanlar[i.ekipman]?.ad ?? i.ekipman;
  final kullanici = b.kullanicilar[i.kullanici]?.ad ?? i.kullanici;
  final malzeme = b.malzemeler[i.malzeme]?.ad ?? i.malzeme;
  final secilen = kullanici == null ? '' : ' ($kullanici)';
  return switch (i.tur) {
    Tur.odunc => '$ekipman → $kullanici',
    Tur.iade => '$ekipman iade alındı',
    Tur.tuket => '$malzeme, ${i.adet} adet kullanıldı$secilen',
    _ => '$malzeme, ${i.adet} adet eklendi$secilen',
  };
}

({Color yazi, Color zemin, IconData simge, String aciklama}) durumGorunumu(
        String durum) =>
    switch (durum) {
      IslemDurumu.yerel => (
          yazi: Renk.yerel,
          zemin: Renk.yerelZemin,
          simge: Icons.schedule,
          aciklama: 'Cihazda kayıtlı, sunucuya gönderilmedi'
        ),
      IslemDurumu.kabul => (
          yazi: Renk.kabul,
          zemin: Renk.kabulZemin,
          simge: Icons.check_circle,
          aciklama: 'Sunucuda kabul edildi'
        ),
      _ => (
          yazi: Renk.red,
          zemin: Renk.redZemin,
          simge: Icons.cancel,
          aciklama: 'Sunucuda reddedildi'
        ),
    };

class DurumEtiketi extends StatelessWidget {
  final String durum;
  const DurumEtiketi(this.durum, {super.key});

  @override
  Widget build(BuildContext context) {
    final g = durumGorunumu(durum);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: g.zemin, borderRadius: BorderRadius.circular(6)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(g.simge, size: 14, color: g.yazi),
        const SizedBox(width: 4),
        Text(durum,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: g.yazi)),
      ]),
    );
  }
}
