import 'package:flutter/material.dart';

import 'ekranlar/ana_ekran.dart';
import 'ekranlar/kurulum_ekrani.dart';
import 'tema.dart';
import 'uygulama.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final uygulama = await Uygulama.ac();
  runApp(MaterialApp(
    title: 'Ekipman',
    debugShowCheckedModeBanner: false,
    theme: temaOlustur(),
    home: ListenableBuilder(
      listenable: uygulama,
      builder: (_, _) => uygulama.cihaz == null
          ? KurulumEkrani(uygulama)
          : AnaEkran(uygulama),
    ),
  ));
}
