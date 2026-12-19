// Grafik boxplot & radar di atas latar terang, skala tunggal 0-120% target.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'engine.dart';
import 'models.dart';
import 'theme.dart';

class BoxplotChart extends StatelessWidget {
  final List<BoxStat> box;
  final void Function(int komponen)? onTapKomponen;
  const BoxplotChart({super.key, required this.box, this.onTapKomponen});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return GestureDetector(
        onTapUp: onTapKomponen == null
            ? null
            : (d) {
                final lebar = (c.maxWidth - 44) / 7;
                final i = ((d.localPosition.dx - 40) / lebar).floor();
                if (i >= 0 && i < 7) onTapKomponen!(i);
              },
        child: CustomPaint(
            size: Size(c.maxWidth, 230), painter: BoxplotPainter(box)),
      );
    });
  }
}

class BoxplotPainter extends CustomPainter {
  final List<BoxStat> box;
  BoxplotPainter(this.box);
  @override
  void paint(Canvas canvas, Size size) {
    const kiri = 40.0, atas = 12.0, bawah = 34.0;
    final h = size.height - atas - bawah;
    double y(double v) => atas + h * (1 - v.clamp(0, 120) / 120);
    final grid = Paint()..color = WarnaGrafik.grid..strokeWidth = 1;
    for (final v in [0, 40, 80, 120]) {
      canvas.drawLine(Offset(kiri, y(v.toDouble())),
          Offset(size.width - 4, y(v.toDouble())), grid);
      _teks(canvas, '$v', Offset(8, y(v.toDouble()) - 6), 10);
    }
    // Garis target 100
    final targetPaint = Paint()
      ..color = WarnaGrafik.target
      ..strokeWidth = 1.6;
    var x = kiri;
    while (x < size.width - 4) {
      canvas.drawLine(Offset(x, y(100)), Offset(math.min(x + 7, size.width - 4), y(100)), targetPaint);
      x += 12;
    }
    _teks(canvas, 'target 100', Offset(size.width - 66, y(100) - 16), 10,
        warna: WarnaGrafik.target, tebal: true);

    final spacing = (size.width - kiri - 8) / 7;
    for (var i = 0; i < 7 && i < box.length; i++) {
      final cx = kiri + spacing * i + spacing / 2;
      final b = box[i];
      if (b.n == 0) {
        _teks(canvas, '—', Offset(cx - 4, y(0) - 18), 12);
      } else if (!b.cukup) {
        // Data <5: titik-titik sesi apa adanya, bukan box palsu.
        for (var j = 0; j < b.skor.length; j++) {
          final dx = cx + (j - (b.skor.length - 1) / 2) * 9;
          canvas.drawCircle(Offset(dx, y(b.skor[j])), 4,
              Paint()..color = WarnaGrafik.tim.withOpacity(0.75));
        }
        canvas.drawCircle(Offset(cx, y(b.terakhir)), 5.5,
            Paint()..color = WarnaGrafik.terakhir);
        _teks(canvas, 'n=${b.n}', Offset(cx - 11, y(0) - 32), 9);
      } else {
        final garis = Paint()..color = WarnaGrafik.tim..strokeWidth = 1.6;
        canvas.drawLine(Offset(cx, y(b.whiskerBawah)),
            Offset(cx, y(b.whiskerAtas)), garis);
        canvas.drawLine(Offset(cx - 7, y(b.whiskerBawah)),
            Offset(cx + 7, y(b.whiskerBawah)), garis);
        canvas.drawLine(Offset(cx - 7, y(b.whiskerAtas)),
            Offset(cx + 7, y(b.whiskerAtas)), garis);
        final rect = Rect.fromLTRB(cx - 16, y(b.q3), cx + 16, y(b.q1));
        canvas.drawRect(rect,
            Paint()..color = WarnaGrafik.tim.withOpacity(0.25));
        canvas.drawRect(rect, garis..style = PaintingStyle.stroke);
        canvas.drawLine(Offset(cx - 16, y(b.median)),
            Offset(cx + 16, y(b.median)),
            Paint()..color = WarnaGrafik.target..strokeWidth = 2.6);
        for (final o in b.outlier) {
          canvas.drawCircle(Offset(cx, y(o)), 3.5,
              Paint()..color = WarnaGrafik.tim);
        }
        canvas.drawCircle(Offset(cx, y(b.terakhir)), 5.5,
            Paint()..color = WarnaGrafik.terakhir);
      }
      if (b.rataTimLain != null) {
        canvas.drawLine(Offset(cx - 20, y(b.rataTimLain!)),
            Offset(cx + 20, y(b.rataTimLain!)),
            Paint()..color = WarnaGrafik.atlet..strokeWidth = 2.2);
      }
      _teks(canvas, kKomponenBox[i], Offset(cx - 11, size.height - 26), 11,
          tebal: true);
      _teks(canvas, 'n=${b.n}', Offset(cx - 11, size.height - 13), 9);
    }
  }

  void _teks(Canvas canvas, String s, Offset o, double ukuran,
      {Color warna = WarnaGrafik.teks, bool tebal = false}) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontSize: ukuran,
              color: warna,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o);
  }

  @override
  bool shouldRepaint(covariant BoxplotPainter old) => old.box != box;
}

class RadarChart extends StatelessWidget {
  final List<double?> atlet;
  final List<double?> timLain;
  const RadarChart({super.key, required this.atlet, required this.timLain});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return CustomPaint(
          size: Size(c.maxWidth, 300),
          painter: RadarPainter(atlet, timLain));
    });
  }
}

class RadarPainter extends CustomPainter {
  final List<double?> atlet;
  final List<double?> timLain;
  RadarPainter(this.atlet, this.timLain);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rMaks = math.min(size.width, size.height) / 2 * 0.72;
    Offset titik(int i, double persen) {
      final a = i * 2 * math.pi / 10 - math.pi / 2;
      final r = rMaks * persen.clamp(0, 120) / 120;
      return Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
    }

    for (final v in [40.0, 80.0, 100.0, 120.0]) {
      final isTarget = v == 100;
      canvas.drawCircle(
          center,
          rMaks * v / 120,
          Paint()
            ..color = isTarget ? WarnaGrafik.target : WarnaGrafik.grid
            ..style = PaintingStyle.stroke
            ..strokeWidth = isTarget ? 1.8 : 1);
    }
    _teks(canvas, '100 target',
        Offset(center.dx + 5, center.dy - rMaks * 100 / 120 - 14), 10,
        warna: WarnaGrafik.target, tebal: true);
    for (var i = 0; i < 10; i++) {
      final ujung = titik(i, 120);
      canvas.drawLine(center, ujung,
          Paint()..color = WarnaGrafik.grid..strokeWidth = 1);
      final a = i * 2 * math.pi / 10 - math.pi / 2;
      final label = Offset(center.dx + (rMaks + 24) * math.cos(a),
          center.dy + (rMaks + 24) * math.sin(a));
      final ada = atlet[i] != null;
      _teksTengah(canvas, kDimensiRadar[i], label, 10,
          warna: ada ? WarnaGrafik.teks : WarnaGrafik.teks.withOpacity(0.45),
          tebal: true);
      if (ada) {
        _teksTengah(canvas, '${atlet[i]!.round()}%',
            Offset(label.dx, label.dy + 12), 10,
            warna: WarnaGrafik.atlet, tebal: true);
      }
    }
    void lapisan(List<double?> data, Color warna, double lebar) {
      final path = Path();
      var mulai = false;
      for (var i = 0; i < 10; i++) {
        final p = titik(i, data[i] ?? 0);
        if (!mulai) {
          path.moveTo(p.dx, p.dy);
          mulai = true;
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = warna.withOpacity(0.18));
      canvas.drawPath(
          path,
          Paint()
            ..color = warna
            ..style = PaintingStyle.stroke
            ..strokeWidth = lebar);
      for (var i = 0; i < 10; i++) {
        if (data[i] != null) {
          canvas.drawCircle(titik(i, data[i]!), 3.5, Paint()..color = warna);
        }
      }
    }

    lapisan(timLain, WarnaGrafik.tim, 2);
    lapisan(atlet, WarnaGrafik.atlet, 3);
  }

  void _teks(Canvas canvas, String s, Offset o, double ukuran,
      {Color warna = WarnaGrafik.teks, bool tebal = false}) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontSize: ukuran,
              color: warna,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o);
  }

  void _teksTengah(Canvas canvas, String s, Offset tengah, double ukuran,
      {Color warna = WarnaGrafik.teks, bool tebal = false}) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontSize: ukuran,
              color: warna,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(tengah.dx - tp.width / 2, tengah.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant RadarPainter old) =>
      old.atlet != atlet || old.timLain != timLain;
}

class LegendaGrafik extends StatelessWidget {
  const LegendaGrafik({super.key});
  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 12, height: 12,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontSize: 12)),
        ]);
    return Wrap(spacing: 14, runSpacing: 6, children: [
      item(WarnaGrafik.atlet, 'Atlet'),
      item(WarnaGrafik.tim, 'Tim lain / sebaran'),
      item(WarnaGrafik.target, 'Target / median'),
      item(WarnaGrafik.terakhir, 'Sesi terakhir'),
    ]);
  }
}

/// Gambar grafik LANGSUNG ke PNG memakai painter yang sama dengan
/// dashboard (bukan foto tangkap layar). Dipakai widget homescreen
/// (skala 1, aman RemoteViews) dan PDF orang tua (skala besar, tajam).
Future<Uint8List> gambarGrafikPng({
  required CustomPainter painter,
  required Size ukuran,
  required Color latar,
  double skala = 1,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.scale(skala);
  canvas.drawRect(Offset.zero & ukuran, Paint()..color = latar);
  const pad = 12.0;
  canvas.translate(pad, pad);
  painter.paint(
      canvas, Size(ukuran.width - pad * 2, ukuran.height - pad * 2));
  final picture = recorder.endRecording();
  final image = await picture.toImage(
      (ukuran.width * skala).round(), (ukuran.height * skala).round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (data == null || data.lengthInBytes == 0) {
    throw StateError('grafik gagal digambar langsung');
  }
  return data.buffer.asUint8List();
}
