import 'package:flutter/material.dart';

import '../metinler.dart';
import '../tema.dart';
import '../uygulama.dart';

/// Demo için deneme paneli: ağ ve pil elle değiştirilir, yanıt kaybı ve yazım
/// sırasında kapanma tetiklenir.
class DenemeEkrani extends StatefulWidget {
  final Uygulama u;
  const DenemeEkrani(this.u, {super.key});

  @override
  State<DenemeEkrani> createState() => _DenemeEkraniState();
}

class _DenemeEkraniState extends State<DenemeEkrani> {
  late final _adres = TextEditingController(text: widget.u.sunucuAdresi);
  String? _sunucuSonucu;

  @override
  void dispose() {
    _adres.dispose();
    super.dispose();
  }

  Future<void> _sunucu() async {
    FocusScope.of(context).unfocus();
    final tamam = await widget.u.sunucuDegistir(_adres.text);
    if (mounted) {
      setState(() => _sunucuSonucu =
          tamam ? 'Başlangıç verisi yenilendi.' : 'Sunucuya ulaşılamadı.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    return ListView(padding: const EdgeInsets.all(12), children: [
      const BolumBasligi('Ağ türü'),
      SegmentedButton<String?>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 46),
            backgroundColor: Colors.white,
            selectedBackgroundColor: Renk.vurgu,
            selectedForegroundColor: Colors.white,
            side: const BorderSide(color: Renk.cizgi),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
        segments: [
          const ButtonSegment(value: null, label: FittedBox(child: Text('Gerçek'))),
          for (final a in agAdlari.entries)
            ButtonSegment(value: a.key, label: FittedBox(child: Text(a.value))),
        ],
        selected: {u.denemeAg},
        onSelectionChanged: (s) =>
            u.denemeDegerleri(ag: s.single, pil: u.denemePil),
      ),
      const SizedBox(height: 4),
      Text('İşletim sisteminden okunan: ${agAdlari[u.gercekAg]}',
          style: const TextStyle(color: Renk.ikincil, fontSize: 13)),
      const SizedBox(height: 18),
      const BolumBasligi('Pil düzeyi'),
      Kutu(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Elle ayarla'),
            subtitle: Text('İşletim sisteminden okunan: %${u.gercekPil}'),
            value: u.denemePil != null,
            onChanged: (acik) => u.denemeDegerleri(
                ag: u.denemeAg, pil: acik ? u.gercekPil : null),
          ),
          if (u.denemePil case final pil?)
            Row(children: [
              Expanded(
                child: Slider(
                    max: 100,
                    divisions: 100,
                    value: pil.toDouble(),
                    onChanged: (v) =>
                        u.denemeDegerleri(ag: u.denemeAg, pil: v.round())),
              ),
              SizedBox(
                  width: 52,
                  child: Text('%$pil',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700))),
            ]),
        ]),
      ),
      const SizedBox(height: 18),
      const BolumBasligi('Hata tetikle'),
      Kutu(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yanıt kaybı'),
            subtitle: const Text('Sonraki senkronizasyonda sunucunun yanıtı atılır.'),
            value: u.yanitKaybi,
            onChanged: (v) => u.tetikleyiciler(yanitKaybi: v),
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yazım sırasında kapanma'),
            subtitle: const Text('Sonraki geçerli işlem yazılırken uygulama kapanır.'),
            value: u.kapanma,
            onChanged: (v) => u.tetikleyiciler(kapanma: v),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      const BolumBasligi('Sunucu'),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextField(
              controller: _adres,
              autocorrect: false,
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _sunucu(),
              decoration: InputDecoration(helperText: _sunucuSonucu)),
        ),
        const SizedBox(width: 8),
        FilledButton(onPressed: _sunucu, child: const Text('Veriyi yenile')),
      ]),
    ]);
  }
}
