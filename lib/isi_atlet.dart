// salinWidget — SATU ISI, TIGA TEMPAT: dashboard = PDF orang tua = widget homescreen.
//
// Semua judul, subjudul, catatan, review, dan pola dihitung SEKALI di
// sini dari sesi mentah yang sama, lalu dipakai apa adanya oleh ketiga
// permukaan. Urutan isinya selalu:
//   a) Review Grafik (input-proses-output-cara capai target)
//   b) Grafik Boxplot
//   c) Grafik Radar 10 Dimensi
//   d) Pola Grafik boxplot
//   e) Pola Grafik radar
import 'engine.dart';
import 'models.dart';
import 'pola.dart';

const String kJudulReview = 'Review Grafik';
const String kJudulBox = 'Distribusi Komponen (Boxplot)';
const String kSubBox =
    'Skala 0-120% target · garis hijau rata-rata tim lain · tap komponen '
    'untuk melihat sesi asalnya';
const String kCatatanBox =
    'Komponen dengan data <5 sesi ditampilkan sebagai titik sesi '
    '(data belum cukup), bukan box palsu.';
const String kJudulRadar = 'Profil Biomotorik (Radar 10 Dimensi)';
String kSubRadar(int nTimLain) =>
    '5 sesi terakhir berbobot, terbaru paling berat · lingkaran 100 = '
    'target · tim lain n=$nTimLain atlet';
const String kCatatanRadar =
    'Dimensi pudar = belum ada data sesi untuk dimensi itu.';
const String kJudulPola = 'Pola Grafik';
const String kLegendaTeks =
    'Atlet (hijau) · Tim lain / sebaran (biru) · Target / median '
    '(kuning) · Sesi terakhir (merah)';

class IsiAtlet {
  final ProfilAtlet profil;
  final ReviewAtlet review;
  final PolaAtlet pola;
  const IsiAtlet(
      {required this.profil, required this.review, required this.pola});

  /// Teks review utuh, sama persis di dashboard, PDF, dan widget.
  String get teksReview => '$kJudulReview\n'
      'Latihan (Input): ${review.input}\n'
      'Proses: ${review.proses}\n'
      'Progres (Output): ${review.progres}\n'
      'Cara Capai Target: ${review.capaiTarget}';

  String _teksSatuPola(PolaHasil p) {
    final buf = StringBuffer()
      ..write('${p.judul}: ${p.nama}\n${p.penjelasan} ${p.langkah}');
    if (p.labelPendamping.isNotEmpty) {
      buf.write('\nPola pendamping: ${p.labelPendamping.join(', ')}.');
    }
    return buf.toString();
  }

  /// Pola boxplot per komponen, sama persis di tiga tempat.
  String get teksPolaBox => pola.box.isEmpty
      ? 'Pola Boxplot: Data Belum Cukup. Belum ada sesi tercatat.'
      : pola.box.map(_teksSatuPola).join('\n\n');

  /// Pola radar 10 dimensi, sama persis di tiga tempat.
  String get teksPolaRadar => _teksSatuPola(pola.radar);

  /// Seluruh pola (boxplot lalu radar) untuk mode Pola di widget.
  String get teksPola => '$kJudulPola\n$teksPolaBox\n\n$teksPolaRadar';
}

/// Hitung isi satu atlet sekali dari sesi mentahnya.
IsiAtlet buatIsiAtlet({
  required ProfilAtlet profil,
  required List<Sesi> sesiAtlet,
  required List<Latihan> master,
}) {
  return IsiAtlet(
    profil: profil,
    review:
        buatReview(profil: profil, sesiAtlet: sesiAtlet, master: master),
    pola: deteksiPolaAtlet(profil),
  );
}
