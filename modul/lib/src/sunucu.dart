/// Sunucu tarafı (K7, 2. ve 3. adımlar).
library;

import 'baslangic.dart';
import 'durum.dart';
import 'islem.dart';

/// Sunucunun cihaza verdiği yanıt.
class SenkronYaniti {
  /// Kayda yeni eklenen işlem sayısı.
  final int gonderilen;

  /// Kayıtta zaten bulunan işlem sayısı.
  final int tekrar;

  /// Gönderilen işlemlerin sonuçları, gönderildikleri sırayla.
  final List<IslemSonucu> sonuclar;

  /// Önceden kayıtta olup durumu veya kodu değişenler, toplam sırayla.
  final List<IslemSonucu> degisenler;

  /// [degisenler] içinde KABUL iken RED olanlar: geri alınan işlemler (K5).
  final List<IslemSonucu> geriAlinanlar;

  /// Sunucu kaydının tamamı, toplam sırayla.
  final List<Islem> kayit;

  SenkronYaniti(
      {required this.gonderilen,
      required this.tekrar,
      required this.sonuclar,
      required this.degisenler,
      required this.geriAlinanlar,
      required this.kayit});

  SenkronYaniti.jsondan(Map<String, dynamic> j)
      : gonderilen = j['gonderilen'],
        tekrar = j['tekrar'],
        sonuclar = [for (final s in j['sonuclar']) IslemSonucu.jsondan(s)],
        degisenler = [for (final s in j['degisenler']) IslemSonucu.jsondan(s)],
        geriAlinanlar = [
          for (final s in j['geri_alinanlar']) IslemSonucu.jsondan(s)
        ],
        kayit = [for (final i in j['kayit']) Islem.jsondan(i)];

  Map<String, dynamic> jsona() => {
        'gonderilen': gonderilen,
        'tekrar': tekrar,
        'sonuclar': [for (final s in sonuclar) s.jsona()],
        'degisenler': [for (final s in degisenler) s.jsona()],
        'geri_alinanlar': [for (final s in geriAlinanlar) s.jsona()],
        'kayit': [for (final i in kayit) i.jsona()],
      };
}

class Sunucu {
  final Baslangic baslangic;

  /// Sunucu kaydı, islem_id -> işlem. Ulaşma sırası kullanılmaz (K3).
  final Map<String, Islem> _kayit = {};

  /// Kaydın son oynatılmış hâli.
  late Oynatma oynatma = oynat(baslangic, const []);

  Sunucu(this.baslangic);

  /// Cihazın gönderdiği işlemleri işler. Aynı işlem ikinci kez gelirse
  /// yalnızca tekrar sayılır, bu yüzden yeniden gönderim zararsızdır.
  SenkronYaniti senkronize(List<Islem> gelenler) {
    final onceki = oynatma.sonuclar;

    var tekrar = 0;
    for (final i in gelenler) {
      if (_kayit.containsKey(i.islemId)) {
        tekrar++;
      } else {
        _kayit[i.islemId] = i;
      }
    }
    oynatma = oynat(baslangic, _kayit.values);

    final simdiki = oynatma.sonuclar;
    // Kod null ise KABUL demektir, yani kodu karşılaştırmak durumu da kapsar.
    final degisenler = [
      for (final s in simdiki.values)
        if (onceki.containsKey(s.islemId) && onceki[s.islemId]!.kod != s.kod) s
    ];
    return SenkronYaniti(
      gonderilen: gelenler.length - tekrar,
      tekrar: tekrar,
      sonuclar: [for (final i in gelenler) simdiki[i.islemId]!],
      degisenler: degisenler,
      geriAlinanlar: [
        for (final s in degisenler)
          if (onceki[s.islemId]!.kabul) s
      ],
      kayit: oynatma.sirali,
    );
  }
}
