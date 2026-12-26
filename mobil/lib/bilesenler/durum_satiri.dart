import 'package:flutter/material.dart';

import '../metinler.dart';
import '../tema.dart';
import '../uygulama.dart';

/// Cihaz, ağ türü, pil düzeyi, bekleyen işlem sayısı ve Senkronla düğmesi.
/// Elle değiştirilmiş değerin altı çizilidir.
class DurumSatiri extends StatelessWidget {
  final Uygulama u;
  const DurumSatiri(this.u, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = u.cihaz!;
    final bekleyen = c.bekleyen.length;
    final kalan = u.kalanBekleme;
    return Material(
      color: Renk.koyu,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 10, 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${c.id}  ${c.baslangic.cihazlar[c.id]?.ad ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFB9C8CE), fontSize: 13)),
                const SizedBox(height: 5),
                Wrap(spacing: 14, runSpacing: 4, children: [
                  _deger(agSimgeleri[c.ag]!, agAdlari[c.ag]!, u.denemeAg != null),
                  _deger(Icons.battery_full, '%${c.pil}', u.denemePil != null),
                  _deger(Icons.schedule, '$bekleyen bekliyor', false,
                      renk: bekleyen > 0 ? const Color(0xFFFFC874) : null),
                ]),
              ]),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: u.senkronSuruyor ? null : u.senkronEt,
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Renk.koyu,
                  disabledBackgroundColor: const Color(0xFF8FA2A9),
                  disabledForegroundColor: Renk.koyu,
                  padding: const EdgeInsets.symmetric(horizontal: 14)),
              icon: const Icon(Icons.sync, size: 20),
              label: Text(kalan > 0 ? '$kalan sn' : 'Senkronla'),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _deger(IconData simge, String metin, bool elle, {Color? renk}) {
    final r = renk ?? Colors.white;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(simge, size: 17, color: r),
      const SizedBox(width: 5),
      Text(metin,
          style: TextStyle(
              color: r,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              decoration: elle ? TextDecoration.underline : null,
              decorationColor: r)),
    ]);
  }
}
