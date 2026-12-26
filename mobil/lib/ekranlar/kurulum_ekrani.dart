import 'package:flutter/material.dart';
import 'package:senkron_modul/senkron_modul.dart';

import '../tema.dart';
import '../uygulama.dart';

/// İlk açılış: sunucudan başlangıç verisi alınır, bu tabletin cihazı seçilir.
class KurulumEkrani extends StatefulWidget {
  final Uygulama u;
  const KurulumEkrani(this.u, {super.key});

  @override
  State<KurulumEkrani> createState() => _KurulumEkraniState();
}

class _KurulumEkraniState extends State<KurulumEkrani> {
  // Emülatörden bilgisayarın adresi. Gerçek cihazda sunucunun yazdığı adres girilir.
  final _adres = TextEditingController(text: 'http://10.0.2.2:8080');
  Baslangic? _b;
  bool _bekliyor = false;
  String? _hata;

  Future<void> _baglan() async {
    setState(() {
      _bekliyor = true;
      _hata = null;
      _b = null;
    });
    try {
      _b = await widget.u.sunucuyaBaglan(_adres.text);
    } on Exception {
      _hata = 'Sunucuya ulaşılamadı. Adresi ve sunucunun açık olduğunu kontrol edin.';
    }
    if (mounted) setState(() => _bekliyor = false);
  }

  @override
  void dispose() {
    _adres.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(24),
                children: [
                  const Text('Bu tableti kur',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text(
                      'Ekipman ve kullanıcı listesi sunucudan alınır. Bu adım yalnızca ilk açılışta gerekir.',
                      style: TextStyle(color: Renk.ikincil, height: 1.4)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _adres,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    onSubmitted: (_) => _baglan(),
                    decoration: InputDecoration(
                        labelText: 'Sunucu adresi', errorText: _hata, errorMaxLines: 3),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                      onPressed: _bekliyor ? null : _baglan,
                      child: Text(_bekliyor ? 'Bağlanıyor…' : 'Bağlan')),
                  if (_b case final b?) ...[
                    const SizedBox(height: 28),
                    const BolumBasligi('Bu tablet hangisi?'),
                    for (final c in b.cihazlar.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                              side: const BorderSide(color: Renk.cizgi),
                              borderRadius: BorderRadius.circular(10)),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: Text(c.id, style: kodYazisi.copyWith(fontSize: 18)),
                            title: Text(c.ad),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => widget.u.cihazSec(c.id, b),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}
