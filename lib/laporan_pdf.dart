// Laporan orang tua berupa PDF A4 (bukan gambar, agar tidak pecah).
// Isi sama persis dashboard/widget (lib/isi_atlet.dart): review,
// boxplot, radar, pola boxplot, pola radar, tabel sesi mentah + rumus,
// dan halaman
// terakhir lambang BABE CLUB + gambar Heru Wingchun air terjun berdampingan.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'charts.dart';
import 'engine.dart';
import 'isi_atlet.dart';
import 'models.dart';
import 'pages.dart' show fmtTanggal;
import 'store.dart';


pw.Widget _judulBagian(String teks) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
      child: pw.Text(teks,
          style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
    );

pw.Widget _bagianReview(String judul, String isi) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.RichText(
        text: pw.TextSpan(children: [
          pw.TextSpan(
              text: '$judul: ',
              style: pw.TextStyle(
                  fontSize: 11.5, fontWeight: pw.FontWeight.bold)),
          pw.TextSpan(text: isi, style: const pw.TextStyle(fontSize: 11.5)),
        ]),
      ),
    );

/// Membuat file PDF laporan satu atlet dan mengembalikan filenya,
/// siap dibagikan lewat share sheet (WA dll).
Future<File> buatPdfLaporan({
  required BuildContext context,
  required AppStore store,
  required Atlet atlet,
}) async {
  final profil = hitungProfil(atlet.id, store.sesi);
  final daftar = store.sesiAtlet(atlet.id); // terbaru dulu
  final isi = buatIsiAtlet(
      profil: profil, sesiAtlet: daftar, master: store.latihan);
  final review = isi.review;
  final peringkat =
      hitungPeringkatBiometrik(store.atlet, store.sesi)[atlet.id];
  final skorBio = peringkat?.detail ?? hitungSkorBiometrik(daftar);
  final pola = isi.pola;

  final logoBytes =
      (await rootBundle.load('assets/images/logo.png')).buffer.asUint8List();
  final splashBytes =
      (await rootBundle.load('assets/images/splash.png')).buffer.asUint8List();
  if (!context.mounted) throw Exception('halaman sudah ditutup');
  // Grafik digambar LANGSUNG memakai painter dashboard, skala 3 tajam.
  final boxBytes = await gambarGrafikPng(
      painter: BoxplotPainter(profil.box),
      ukuran: const Size(720, 300),
      latar: Colors.white,
      skala: 3);
  final radarBytes = await gambarGrafikPng(
      painter: RadarPainter(profil.radar, profil.radarTimLain),
      ukuran: const Size(660, 380),
      latar: Colors.white,
      skala: 3);

  final logo = pw.MemoryImage(logoBytes);
  final splash = pw.MemoryImage(splashBytes);
  final doc = pw.Document(
    title: 'Laporan Performa ${atlet.nama} - Zona Beladiri',
    author: 'Heru Wingchun.Hapki',
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (ctx) => pw.Text(
        'Zona Beladiri - Laporan Performa ${atlet.nama} - '
        'halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
      ),
      build: (ctx) => [
        // Kepala laporan berlambang BABE CLUB.
        pw.Row(children: [
          pw.Image(logo, width: 64, height: 64),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Laporan Performa ${atlet.nama}',
                      style: pw.TextStyle(
                          fontSize: 22, fontWeight: pw.FontWeight.bold)),
                  pw.Text(
                      'Zona Beladiri - Papan Performa Member - BABE CLUB',
                      style: const pw.TextStyle(
                          fontSize: 11.5, color: PdfColors.grey700)),
                  pw.Text(
                      'Level ${atlet.level.label} - ${fmtTanggal(DateTime.now())} - '
                      'total ${profil.totalSesi} sesi tercatat',
                      style: const pw.TextStyle(fontSize: 11.5)),
                ]),
          ),
        ]),
        pw.Divider(thickness: 1.2, color: PdfColors.teal700),
        pw.Text(
          'Semua angka di laporan ini dihitung dari sesi latihan mentah '
          'yang tercatat di tabel belakang. Skor adalah hasil dibanding '
          'target level, skala 0-120% (100 = target tercapai).',
          style: const pw.TextStyle(fontSize: 11.5),
        ),

        _judulBagian('Skor Biometrik & Peringkat'),
        if (skorBio.cukup) ...[
          pw.Text(
            'Skor Biometrik ${skorBio.skor!.round()} · '
            'Box ${skorBio.nilaiBox!.round()} · '
            'Radar ${skorBio.nilaiRadar!.round()} · '
            'Peringkat ${peringkat!.peringkat} dari '
            '${peringkat.totalMurid} murid',
            style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ] else
          pw.Text(
            'Skor Biometrik: Data Belum Cukup '
            '(Box ${skorBio.komponenBoxTerisi}/7 · '
            'Radar ${skorBio.dimensiRadarTerisi}/10)',
            style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        pw.SizedBox(height: 4),
        pw.Text('Utama: ${skorBio.utama}',
            style: const pw.TextStyle(fontSize: 11.5)),
        pw.Text('Pendamping: ${skorBio.pendampingTeks}',
            style: const pw.TextStyle(fontSize: 11.5)),
        pw.SizedBox(height: 4),
        pw.Text(
          'Median boxplot: ${[
            for (var i = 0; i < kKomponenBox.length; i++)
              if (skorBio.medianBox[i] != null)
                '${kKomponenBox[i]} ${skorBio.medianBox[i]!.round()}'
          ].join(' · ')}',
          style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
        ),
        pw.Text(
          'Nilai radar: ${[
            for (var i = 0; i < kDimensiRadar.length; i++)
              if (skorBio.nilaiDimensiRadar[i] != null)
                '${kDimensiRadar[i]} ${skorBio.nilaiDimensiRadar[i]!.round()}'
          ].join(' · ')}',
          style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 4),
        pw.Text(kRumusSkorBiometrik,
            style: const pw.TextStyle(
                fontSize: 10.5, color: PdfColors.grey700)),

        // Urutan sama persis dashboard/widget: Review, Boxplot,
        // Radar, Pola boxplot, Pola radar (lib/isi_atlet.dart).
        _judulBagian(kJudulReview),
        _bagianReview('Latihan (Input)', review.input),
        _bagianReview('Proses', review.proses),
        _bagianReview('Progres (Output)', review.progres),
        _bagianReview('Cara Capai Target', review.capaiTarget),

        _judulBagian(kJudulBox),
        pw.Text(kSubBox,
            style:
                const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700)),
        pw.Image(pw.MemoryImage(boxBytes), width: 523),
        pw.Text(kLegendaTeks,
            style:
                const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700)),
        pw.Text(kCatatanBox,
            style:
                const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700)),

        _judulBagian(kJudulRadar),
        pw.Text(kSubRadar(profil.nTimLain),
            style:
                const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700)),
        pw.Image(pw.MemoryImage(radarBytes), width: 460),
        pw.Text(kLegendaTeks,
            style:
                const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700)),
        if (profil.radar.any((v) => v == null))
          pw.Text(kCatatanRadar,
              style: const pw.TextStyle(
                  fontSize: 10.5, color: PdfColors.grey700)),

        _judulBagian(kJudulPola),
        for (final p in [...pola.box, pola.radar]) ...[
          pw.RichText(
            text: pw.TextSpan(children: [
              pw.TextSpan(
                  text: '${p.judul}: ${p.nama}\n',
                  style: pw.TextStyle(
                      fontSize: 11.5, fontWeight: pw.FontWeight.bold)),
              pw.TextSpan(
                  text: '${p.penjelasan} ${p.langkah}',
                  style: const pw.TextStyle(fontSize: 11.5)),
              if (p.labelPendamping.isNotEmpty)
                pw.TextSpan(
                    text: '\nPola pendamping: '
                        '${p.labelPendamping.join(', ')}.',
                    style: const pw.TextStyle(
                        fontSize: 10.5, color: PdfColors.grey700)),
            ]),
          ),
          pw.SizedBox(height: 8),
        ],

        _judulBagian('Tabel Sesi Mentah, Target & Rumus Skor'),
        pw.Text(
          'Rumus: latihan total (reps/detik tahan) = jumlah semua set '
          'dibanding target level; sprint/reaksi = target dibagi hasil '
          'tercepat; lompat/mobilitas = hasil terbaik dibanding target. '
          'Hasil dibatasi skala 0-120%.',
          style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 6),
        if (daftar.isEmpty)
          pw.Text('Belum ada sesi tercatat.',
              style: const pw.TextStyle(fontSize: 11.5))
        else
          pw.TableHelper.fromTextArray(
            headers: const [
              'Tanggal',
              'Latihan (Klasifikasi)',
              'Level',
              'Hasil, Target & Rumus',
              'Skor'
            ],
            data: [
              for (final s in daftar)
                [
                  fmtTanggal(s.tanggal),
                  '${s.namaLatihan}\n(${s.daftarKlasifikasi.join(', ')})',
                  s.level.label,
                  rumusSesi(s),
                  '${skorSesi(s).round()}%',
                ],
            ],
            headerStyle:
                pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColors.teal50),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.1),
              1: pw.FlexColumnWidth(1.8),
              2: pw.FlexColumnWidth(0.8),
              3: pw.FlexColumnWidth(3.2),
              4: pw.FlexColumnWidth(0.7),
            },
          ),
        pw.SizedBox(height: 18),
        pw.Text('dibuat oleh Heru Wingchun.Hapki!!!',
            style: pw.TextStyle(
                fontSize: 11.5,
                fontStyle: pw.FontStyle.italic,
                fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );

  // Halaman terakhir: lambang BABE CLUB dan gambar Heru Wingchun
  // air terjun berdampingan (side by side).
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (ctx) => pw.Column(children: [
        pw.Text('BABE CLUB - Zona Beladiri',
            style: pw.TextStyle(
                fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Text('Heru Wingchun - Selamat Datang',
            style: const pw.TextStyle(
                fontSize: 13, color: PdfColors.teal700)),
        pw.SizedBox(height: 24),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(
            child: pw.Column(children: [
              pw.Image(logo, height: 320, fit: pw.BoxFit.contain),
              pw.SizedBox(height: 10),
              pw.Text('Lambang BABE CLUB',
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ]),
          ),
          pw.SizedBox(width: 18),
          pw.Expanded(
            child: pw.Column(children: [
              pw.Image(splash, height: 320, fit: pw.BoxFit.contain),
              pw.SizedBox(height: 10),
              pw.Text('Heru Wingchun',
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ]),
          ),
        ]),
        pw.Spacer(),
        pw.Text('dibuat oleh Heru Wingchun.Hapki!!!',
            style: pw.TextStyle(
                fontSize: 12,
                fontStyle: pw.FontStyle.italic,
                fontWeight: pw.FontWeight.bold)),
      ]),
    ),
  );

  final bytes = await doc.save();
  final dir = await getTemporaryDirectory();
  final namaFile =
      'laporan-${atlet.nama.replaceAll(' ', '-').toLowerCase()}.pdf';
  final file = File('${dir.path}/$namaFile');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}
