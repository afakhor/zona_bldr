// Laporan orang tua berupa PDF A4 (bukan gambar, agar tidak pecah).
// Isi: kepala berlambang, grafik boxplot+radar dari mesin yang sama,
// review input-proses-output, tabel sesi mentah + rumus, dan halaman
// terakhir lambang BABE CLUB + gambar Heru Wingchun air terjun berdampingan.
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:screenshot/screenshot.dart';
import 'charts.dart';
import 'engine.dart';
import 'models.dart';
import 'pages.dart' show fmtTanggal;
import 'pola.dart';
import 'store.dart';

Future<Uint8List> _tangkapGrafik(Widget grafik, double tinggi) async {
  // Pola sama dengan widget_sync.dart yang sudah terbukti jalan di CI/HP.
  final Uint8List? bytes = await ScreenshotController().captureFromWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Container(
          width: 720,
          height: tinggi,
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: grafik,
        ),
      ),
    ),
    targetSize: Size(720, tinggi),
    pixelRatio: 3,
    delay: const Duration(milliseconds: 120),
  );
  if (bytes == null || bytes.isEmpty) {
    throw Exception('grafik gagal digambar');
  }
  return bytes;
}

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
  final review = buatReview(
      profil: profil, sesiAtlet: daftar, master: store.latihan);
  final pola = deteksiPolaAtlet(profil);

  final logoBytes =
      (await rootBundle.load('assets/images/logo.png')).buffer.asUint8List();
  final splashBytes =
      (await rootBundle.load('assets/images/splash.png')).buffer.asUint8List();
  if (!context.mounted) throw Exception('halaman sudah ditutup');
  final boxBytes = await _tangkapGrafik(
    Column(mainAxisSize: MainAxisSize.min, children: [
      BoxplotChart(box: profil.box),
      const SizedBox(height: 8),
      const LegendaGrafik(),
    ]),
    320,
  );
  if (!context.mounted) throw Exception('halaman sudah ditutup');
  final radarBytes = await _tangkapGrafik(
    RadarChart(atlet: profil.radar, timLain: profil.radarTimLain),
    340,
  );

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

        _judulBagian('Distribusi Komponen (Boxplot)'),
        pw.Image(pw.MemoryImage(boxBytes), width: 523),
        pw.Text(
          'Kotak = sebaran tengah hasil, garis di dalam kotak = nilai '
          'tengah (median), titik merah = sesi terakhir, garis hijau = '
          'rata-rata tim lain, garis putus-putus kuning = target 100. '
          'Komponen dengan data kurang dari 5 sesi ditampilkan sebagai '
          'titik-titik apa adanya.',
          style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
        ),

        _judulBagian('Profil Biomotorik (Radar)'),
        pw.Image(pw.MemoryImage(radarBytes), width: 460),
        pw.Text(
          'Hijau = atlet ini (rata-rata berbobot 5 sesi terakhir per '
          'dimensi, sesi terbaru berbobot terbesar), biru = rata-rata '
          'tim lain, lingkaran kuning = target 100%. Dimensi tanpa data '
          'dibiarkan kosong apa adanya.',
          style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
        ),

        _judulBagian('Review Grafik: Input - Proses - Output'),
        _bagianReview('Latihan (Input)', review.input),
        _bagianReview('Proses', review.proses),
        _bagianReview('Progres (Output)', review.progres),
        _bagianReview('Cara Capai Target', review.capaiTarget),

        _judulBagian('Pola Grafik (Deteksi Dinamis)'),
        pw.Text(
          'Nama pola dirakit dari angka sesi atlet ini sendiri: pola '
          'dasar bentuk grafiknya, posisinya terhadap target, '
          'konsistensinya, trennya, dan kejadian khususnya.',
          style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 6),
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
                  '${s.namaLatihan}\n(${s.klasifikasi})',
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
