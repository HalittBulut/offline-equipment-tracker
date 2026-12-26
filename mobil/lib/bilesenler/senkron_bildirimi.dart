import 'package:flutter/material.dart';
import 'package:senkron_modul/senkron_modul.dart';

import '../metinler.dart';
import '../tema.dart';
import '../uygulama.dart';

/// Son senkronizasyonun sonucu ve geri alınan işlem uyarısı. İkisi ayrıdır:
/// uyarı, kullanıcı kapatana kadar durur.
class SenkronBildirimAlani extends StatelessWidget {
  final Uygulama u;
  const SenkronBildirimAlani(this.u, {super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
        if (u.geriAlinanlar.isNotEmpty) _geriAlinanlar(),
        if (u.senkronBildirimi case final b?) b.kod != null ? _red(b.kod!) : _tamam(b.sonuc!),
      ]);

  Widget _serit(
          {required Color zemin,
          required Color yazi,
          required IconData simge,
          required Widget icerik,
          required VoidCallback kapat}) =>
      Material(
        color: zemin,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Row(children: [
            Icon(simge, color: yazi, size: 20),
            const SizedBox(width: 10),
            Expanded(
                child: DefaultTextStyle.merge(
                    style: TextStyle(color: yazi, fontSize: 14, height: 1.35),
                    child: icerik)),
            IconButton(
                onPressed: kapat,
                tooltip: 'Kapat',
                icon: Icon(Icons.close, size: 20, color: yazi)),
          ]),
        ),
      );

  Widget _tamam(SenkronSonucu s) {
    final red = s.sonuclar.where((x) => !x.kabul).toList();
    return _serit(
      zemin: Renk.kabulZemin,
      yazi: Renk.kabul,
      simge: Icons.cloud_done,
      kapat: u.bildirimiKapat,
      icerik: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            'Gönderilen ${s.gonderilen}   Alınan ${s.alinan}   Beklemede ${s.kalan}'
            '${s.tekrar > 0 ? '   Tekrar ${s.tekrar}' : ''}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final r in red)
          Text('${r.islemId} sunucuda reddedildi: ${r.kod}',
              style: const TextStyle(color: Renk.red, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _red(String kod) => _serit(
        zemin: Renk.yerelZemin,
        yazi: Renk.yerel,
        simge: Icons.cloud_off,
        kapat: u.bildirimiKapat,
        icerik: Text.rich(TextSpan(children: [
          TextSpan(text: '$kod  ', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: kodAciklamasi(kod)),
        ])),
      );

  Widget _geriAlinanlar() {
    final b = u.cihaz!.baslangic;
    return _serit(
      zemin: Renk.red,
      yazi: Colors.white,
      simge: Icons.undo,
      kapat: u.geriAlinanlariKapat,
      icerik: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 120),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${u.geriAlinanlar.length} işlem geri alındı',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            for (final (islem, kod) in u.geriAlinanlar)
              Text('${islem.islemId}  ${islemOzeti(b, islem)}: $kod'),
          ]),
        ),
      ),
    );
  }
}
