import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../tema.dart';

/// Kamera görüntüsü ve elle giriş alanı. Okunan metni yorumlamadan iletir.
class QrOkuyucu extends StatefulWidget {
  /// İşlem türü. Değişince aynı kod yeniden okunabilir.
  final String tur;
  final String yonerge;
  final ValueChanged<String> okundu;
  const QrOkuyucu(
      {super.key, required this.tur, required this.yonerge, required this.okundu});

  @override
  State<QrOkuyucu> createState() => _QrOkuyucuState();
}

class _QrOkuyucuState extends State<QrOkuyucu> {
  final _kamera = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 400);
  final _elle = TextEditingController();

  // Kamera aynı kodu saniyede birkaç kez okur. Kod görüntüden 2 sn çıkmadan
  // yeniden iletilmez, yoksa tek okutma art arda işlem sayılırdı.
  String? _sonMetin;
  DateTime _sonGorulme = DateTime(0);

  bool _cokKod = false;

  void _kameradan(BarcodeCapture y) {
    final metinler = {for (final k in y.barcodes) ?k.rawValue};
    if (metinler.isEmpty) return;
    // Hangi ekipmanın istendiği belli değilse hiçbiri iletilmez.
    if (_cokKod != metinler.length > 1) {
      setState(() => _cokKod = metinler.length > 1);
    }
    if (_cokKod) return;
    final metin = metinler.single;
    final simdi = DateTime.now();
    final ayni = metin == _sonMetin &&
        simdi.difference(_sonGorulme) < const Duration(seconds: 2);
    _sonMetin = metin;
    _sonGorulme = simdi;
    if (ayni) return;
    HapticFeedback.mediumImpact();
    widget.okundu(metin);
  }

  void _elden() {
    widget.okundu(_elle.text.trim());
    _elle.clear();
  }

  @override
  void didUpdateWidget(QrOkuyucu eski) {
    super.didUpdateWidget(eski);
    if (eski.tur != widget.tur) _sonMetin = null;
  }

  @override
  void dispose() {
    _kamera.dispose();
    _elle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColoredBox(
              color: Renk.koyu,
              child: Stack(fit: StackFit.expand, children: [
                MobileScanner(
                  controller: _kamera,
                  onDetect: _kameradan,
                  errorBuilder: (_, _) => const Center(
                      child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Kamera açılamadı. QR metnini aşağıya yazın.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white)),
                  )),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    color: const Color(0xB313262F),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Text(
                        _cokKod
                            ? 'Birden fazla kod görünüyor, tek kod gösterin'
                            : widget.yonerge,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _elle,
          autocorrect: false,
          enableSuggestions: false,
          style: kodYazisi,
          onSubmitted: (_) => _elden(),
          decoration: InputDecoration(
            hintText: 'QR metnini elle gir',
            hintStyle: const TextStyle(
                fontFamily: 'Roboto', fontWeight: FontWeight.w400, color: Renk.ikincil),
            suffixIcon: IconButton(
                onPressed: _elden,
                tooltip: 'QR metnini kullan',
                icon: const Icon(Icons.keyboard_return)),
          ),
        ),
      ]);
}
