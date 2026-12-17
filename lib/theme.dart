// Cangkok sistem tema Putra Surabaya (AppThemes) versi ringan & SELALU TERANG.
// Dark mode = false, light mode = always true (keputusan Wingchun 2026-12-17).
// Blob statis lembut tanpa blur besar agar enteng di HP lama.
import 'package:flutter/material.dart';

class TemaTerang {
  final String id;
  final String nama;
  final Color latar;
  final Color aksen; // seed
  final List<Color> blob;
  const TemaTerang(this.id, this.nama, this.latar, this.aksen, this.blob);

  ThemeData get themeData {
    const teks = Color(0xFF1A1C1E);
    final scheme = ColorScheme.fromSeed(
        seedColor: aksen, brightness: Brightness.light);
    final base = ThemeData(
      brightness: Brightness.light,
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: latar,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: teks, displayColor: teks),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: teks,
        titleTextStyle:
            TextStyle(color: teks, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardTheme(
        color: Colors.white.withOpacity(0.92),
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.92),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withOpacity(0.96),
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white.withOpacity(0.9),
      ),
    );
  }

  Widget latarBuilder({required Widget child}) {
    return Stack(children: [
      Container(color: latar),
      Positioned(top: -120, left: -80, child: _Blob(340, blob[0])),
      Positioned(top: 160, right: -110, child: _Blob(360, blob[1])),
      Positioned(bottom: -120, left: 10, child: _Blob(380, blob[2])),
      // Scrim terang penjamin kontras teks di atas blob.
      Positioned.fill(child: Container(color: Colors.white.withOpacity(0.35))),
      child,
    ]);
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob(this.size, this.color);
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withOpacity(0)]),
        ),
      );
}

/// Hanya tema terang dari Putra Surabaya. Default: Blended Bright Teal.
const List<TemaTerang> kTemaTerang = [
  TemaTerang('blended-bright', 'Blended Bright Teal', Color(0xFFFFFDF9),
      Color(0xFF00BFA6), [Color(0xFFEAD09D), Color(0xFFB9D7EA), Color(0xFFD6C7E8)]),
  TemaTerang('golden-hour', 'Golden Hour', Color(0xFFFFF8E6),
      Color(0xFFB8860B), [Color(0xFFDFB76C), Color(0xFF9FA872), Color(0xFFFFF9E6)]),
  TemaTerang('sakura', 'Sakura Blush', Color(0xFFFFF1F2),
      Color(0xFFEC4899), [Color(0xFFFDA4AF), Color(0xFFF0ABFC), Color(0xFFBAE6FD)]),
  TemaTerang('matcha', 'Matcha Latte', Color(0xFFF1F8E9),
      Color(0xFF558B2F), [Color(0xFFAED581), Color(0xFFD7CCC8), Color(0xFFFFF9C4)]),
  TemaTerang('ocean', 'Ocean Breeze', Color(0xFFE0F7FA),
      Color(0xFF0288D1), [Color(0xFF4FC3F7), Color(0xFF26C6DA), Color(0xFFB2EBF2)]),
  TemaTerang('forest', 'Forest Dew', Color(0xFFE8F5E9),
      Color(0xFF2E7D32), [Color(0xFF66BB6A), Color(0xFF26A69A), Color(0xFFDCEDC8)]),
  TemaTerang('sunset', 'Sunset Sorbet', Color(0xFFFFF7ED),
      Color(0xFFF97316), [Color(0xFFFF8A65), Color(0xFFFFB74D), Color(0xFFF48FB1)]),
  TemaTerang('lavender', 'Lavender Haze', Color(0xFFF3E8FF),
      Color(0xFF9333EA), [Color(0xFFC084FC), Color(0xFFF0ABFC), Color(0xFF93C5FD)]),
  TemaTerang('mocha', 'Mocha Mousse', Color(0xFFEFEBE9),
      Color(0xFF795548), [Color(0xFFA18072), Color(0xFFD7CCC8), Color(0xFFFFCC80)]),
  TemaTerang('nordic', 'Nordic Frost', Color(0xFFECEFF1),
      Color(0xFF546E7A), [Color(0xFF90A4AE), Color(0xFFB0BEC5), Color(0xFFCFD8DC)]),
  TemaTerang('desert', 'Desert Sand', Color(0xFFFAF3E0),
      Color(0xFFC47F42), [Color(0xFFD8B48C), Color(0xFFE2725B), Color(0xFFF6EAC2)]),
  TemaTerang('olive', 'Olive Minimal', Color(0xFFF4F1EA),
      Color(0xFF7A8B5A), [Color(0xFF9CA986), Color(0xFFD6D0C0), Color(0xFFEDE8D0)]),
];

TemaTerang temaDariId(String? id) =>
    kTemaTerang.firstWhere((t) => t.id == id, orElse: () => kTemaTerang.first);

/// Warna makna grafik, disesuaikan latar terang.
class WarnaGrafik {
  static const atlet = Color(0xFF16A34A); // hijau
  static const tim = Color(0xFF0284C7); // biru
  static const target = Color(0xFFD97706); // amber
  static const terakhir = Color(0xFFE11D48); // merah
  static const grid = Color(0xFFCBD5E1);
  static const teks = Color(0xFF334155);
}
