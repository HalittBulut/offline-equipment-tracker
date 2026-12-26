/// Yerel veri tabanı (K10). Uygulama kapanınca korunması gereken her şey burada.
///
/// cihaz     tek satır: seçilen cihaz, saat, sayaç, son başlangıç verisi,
///           sunucu adresi ve deneme panelinde elle girilen ağ ile pil
/// bekleyen  sunucuya henüz ulaşmamış işlemler
/// bilinen   son başarılı senkronizasyonda alınan sunucu kaydı
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart';
import 'package:senkron_modul/senkron_modul.dart';
import 'package:sqflite/sqflite.dart';

const _islemSutunlari = '''(
  islem_id TEXT PRIMARY KEY, cihaz TEXT NOT NULL, saat INTEGER NOT NULL,
  tur TEXT NOT NULL, ekipman TEXT, kullanici TEXT, malzeme TEXT, adet INTEGER)''';

class VeriTabani {
  final Database _db;
  VeriTabani._(this._db);

  static Future<VeriTabani> ac() async {
    final yol = join(await getDatabasesPath(), 'ekipman.db');
    return VeriTabani._(await openDatabase(yol, version: 1, onCreate: (db, _) async {
      await db.execute('''CREATE TABLE cihaz (
        tek INTEGER PRIMARY KEY CHECK (tek = 1),
        cihaz_id TEXT, saat INTEGER NOT NULL DEFAULT 0, sayac INTEGER NOT NULL DEFAULT 0,
        baslangic TEXT, sunucu TEXT, deneme_ag TEXT, deneme_pil INTEGER)''');
      await db.execute('CREATE TABLE bekleyen $_islemSutunlari');
      await db.execute('CREATE TABLE bilinen $_islemSutunlari');
      await db.insert('cihaz', {'tek': 1});
    }));
  }

  Future<Map<String, Object?>> cihazSatiri() async =>
      (await _db.query('cihaz')).single;

  Future<void> cihazGuncelle(Map<String, Object?> alanlar) =>
      _db.update('cihaz', alanlar);

  Future<KaliciVeri> veriOku() async {
    Future<List<Islem>> oku(String tablo) async => [
          for (final s in await _db.query(tablo, orderBy: 'saat'))
            Islem.jsondan(s)
        ];
    final c = await cihazSatiri();
    return KaliciVeri(
        bekleyen: await oku('bekleyen'),
        bilinen: await oku('bilinen'),
        saat: c['saat'] as int,
        sayac: c['sayac'] as int);
  }

  Future<void> baslangicYaz(Baslangic b) =>
      cihazGuncelle({'baslangic': jsonEncode(b.json)});

  /// İşlem, saat ve sayaç tek bir atomik yazımla kaydedilir.
  ///
  /// [kapanma] deneme panelinden gelir: işlem satırı yazıldıktan sonra, saat ve
  /// sayaç yazılmadan ve COMMIT yapılmadan süreç sonlandırılır. SQLite bir
  /// sonraki açılışta yarım kalan yazımı geri alır.
  Future<void> islemYaz(YeniIslem y, {bool kapanma = false}) =>
      _db.transaction((t) async {
        await t.insert('bekleyen', y.islem.jsona());
        if (kapanma) Process.killPid(pid, ProcessSignal.sigkill);
        await t.update('cihaz', {'saat': y.saat, 'sayac': y.sayac});
      });

  /// Başarılı senkronizasyonun bütün değişiklikleri tek atomik yazımdır.
  Future<void> senkronYaz(KaliciVeri v) => _db.transaction((t) async {
        final toplu = t.batch();
        toplu.delete('bekleyen');
        toplu.delete('bilinen');
        for (final i in v.bekleyen) {
          toplu.insert('bekleyen', i.jsona());
        }
        for (final i in v.bilinen) {
          toplu.insert('bilinen', i.jsona());
        }
        toplu.update('cihaz', {'saat': v.saat, 'sayac': v.sayac});
        await toplu.commit(noResult: true);
      });
}
