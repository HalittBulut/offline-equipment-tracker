/// Renkler ve ortak biçimler. Durum renkleri her ekranda aynı anlama gelir:
/// turuncu YEREL, yeşil KABUL, kırmızı RED.
library;

import 'package:flutter/material.dart';

abstract final class Renk {
  static const koyu = Color(0xFF13262F);
  static const vurgu = Color(0xFF0E6377);
  static const zemin = Color(0xFFF1F4F4);
  static const cizgi = Color(0xFFD3DBDD);
  static const metin = Color(0xFF16242B);
  static const ikincil = Color(0xFF4D5F67);

  static const yerel = Color(0xFF8A4B00);
  static const yerelZemin = Color(0xFFFFF0D9);
  static const kabul = Color(0xFF17603A);
  static const kabulZemin = Color(0xFFDFF2E6);
  static const red = Color(0xFFA3221B);
  static const redZemin = Color(0xFFFCE5E2);
}

ThemeData temaOlustur() {
  final sekil = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Renk.vurgu).copyWith(
      primary: Renk.vurgu,
      surface: Colors.white,
      onSurface: Renk.metin,
      onSurfaceVariant: Renk.ikincil,
      outline: Renk.cizgi,
      outlineVariant: Renk.cizgi,
      secondaryContainer: const Color(0xFFD3E8ED),
      onSecondaryContainer: Renk.koyu,
      error: Renk.red,
    ),
    scaffoldBackgroundColor: Renk.zemin,
    dividerTheme: const DividerThemeData(color: Renk.cizgi, space: 1, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48),
            shape: sekil,
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Renk.cizgi)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
        height: 64, backgroundColor: Colors.white, elevation: 0),
    navigationRailTheme:
        const NavigationRailThemeData(backgroundColor: Colors.white),
  );
}

/// İşlem numaraları ve kodlar eş aralıklı yazılır, alt alta hizalı okunur.
const kodYazisi = TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700);

/// Beyaz zeminli, ince çerçeveli bölüm.
class Kutu extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Kutu({super.key, required this.child, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Renk.cizgi),
            borderRadius: BorderRadius.circular(10)),
        child: Padding(padding: padding, child: child),
      );
}

class BolumBasligi extends StatelessWidget {
  final String metin;
  const BolumBasligi(this.metin, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(metin,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: Renk.ikincil)),
      );
}
