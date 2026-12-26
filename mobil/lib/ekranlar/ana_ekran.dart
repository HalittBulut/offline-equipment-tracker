import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bilesenler/durum_satiri.dart';
import '../bilesenler/senkron_bildirimi.dart';
import '../tema.dart';
import '../uygulama.dart';
import 'deneme_ekrani.dart';
import 'islem_ekrani.dart';
import 'kayitlar_ekrani.dart';

/// Durum satırı ve senkronizasyon sonucu her ekranda üsttedir.
class AnaEkran extends StatefulWidget {
  final Uygulama u;
  const AnaEkran(this.u, {super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  int _secili = 0;

  // Telefon ve tablet düzeni arasında geçişte ekranın durumu korunur.
  final _islem = GlobalKey();

  static const _hedefler = [
    (Icons.qr_code_scanner, 'İşlem'),
    (Icons.list_alt, 'Kayıtlar'),
    (Icons.tune, 'Deneme'),
  ];

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    final genis = MediaQuery.sizeOf(context).width >= 840;

    final ekran = switch (_secili) {
      0 when genis => Row(children: [
          Expanded(flex: 6, child: IslemEkrani(u, key: _islem)),
          const VerticalDivider(),
          Expanded(flex: 5, child: KayitlarEkrani(u)),
        ]),
      0 => IslemEkrani(u, key: _islem),
      1 => KayitlarEkrani(u),
      _ => DenemeEkrani(u),
    };

    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(children: [
          DurumSatiri(u),
          SenkronBildirimAlani(u),
          Expanded(
            child: SafeArea(
              top: false,
              bottom: genis,
              child: genis
                  ? Row(children: [
                      NavigationRail(
                        selectedIndex: _secili,
                        onDestinationSelected: (i) => setState(() => _secili = i),
                        labelType: NavigationRailLabelType.all,
                        groupAlignment: 0,
                        destinations: [
                          for (final (simge, ad) in _hedefler)
                            NavigationRailDestination(icon: Icon(simge), label: Text(ad))
                        ],
                      ),
                      const VerticalDivider(),
                      Expanded(child: ekran),
                    ])
                  : ekran,
            ),
          ),
        ]),
        bottomNavigationBar: genis
            ? null
            : DecoratedBox(
                decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Renk.cizgi))),
                child: NavigationBar(
                  selectedIndex: _secili,
                  onDestinationSelected: (i) => setState(() => _secili = i),
                  destinations: [
                    for (final (simge, ad) in _hedefler)
                      NavigationDestination(icon: Icon(simge), label: ad)
                  ],
                ),
              ),
      ),
    );
  }
}
