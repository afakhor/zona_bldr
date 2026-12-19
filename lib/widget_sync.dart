// Sinkronisasi widget homescreen: gambar grafik digambar ulang dari mesin
// yang sama setiap data berubah; snapshot JSON dibaca Kotlin agar tombol
// prev/next atlet dan tukar Boxplot/Radar bekerja tanpa membuka aplikasi.
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'charts.dart';
import 'engine.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

final _shot = ScreenshotController();

String _jam(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
String _tgl(DateTime t) => '${t.day}/${t.month}/${t.year}';

Future<void> sinkronWidget(AppStore store) async {
  try {
    final tema = temaDariId(store.temaId);
    final dir = await getApplicationSupportDirectory();
    final daftar = <Map<String, dynamic>>[];
    for (final a in store.atlet) {
      final profil = hitungProfil(a.id, store.sesi);
      // Ukuran bitmap widget harus kecil: RemoteViews membuang bitmap
      // yang terlalu besar (kotak abu-abu kosong di homescreen).
      final boxImg = await _gambar(
          dir, 'widget_${a.id}_box.png', tema,
          BoxplotChart(box: profil.box), 700, 300);
      final radarImg = await _gambar(
          dir, 'widget_${a.id}_radar.png', tema,
          RadarChart(atlet: profil.radar, timLain: profil.radarTimLain),
          600, 360);
      final terakhir = profil.sesiTerakhir;
      daftar.add({
        'id': a.id,
        'nama': a.nama,
        'level': a.level.label,
        'boxImg': boxImg,
        'radarImg': radarImg,
        'detail': terakhir == null
            ? 'Belum ada sesi · tap + untuk input'
            : '${terakhir.namaLatihan} ${skorSesi(terakhir).round()}% · '
                '${_tgl(terakhir.tanggal)}',
        'info': buatReview(
                profil: profil,
                sesiAtlet: store.sesiAtlet(a.id),
                master: store.latihan)
            .ringkasWidget,
      });
    }
    final snapshot = {
      'atlet': daftar,
      'terpilihId': store.atletTerpilih?.id,
      'latar': '#${tema.latar.value.toRadixString(16).padLeft(8, '0').substring(2)}',
      'update': _jam(DateTime.now()),
    };
    await HomeWidget.saveWidgetData<String>('snapshot', jsonEncode(snapshot));
    await HomeWidget.updateWidget(
        name: 'WidgetProvider', androidName: 'WidgetProvider');
  } catch (_) {
    // Widget gagal sinkron tidak boleh mengganggu aplikasi utama.
  }
}

Future<String> _gambar(Directory dir, String nama, TemaTerang tema,
    Widget grafik, double lebar, double tinggi) async {
  final bytes = await _shot.captureFromWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: tema.themeData,
      home: Scaffold(
        backgroundColor: tema.latar,
        body: Container(
          width: lebar,
          height: tinggi,
          color: tema.latar,
          padding: const EdgeInsets.all(18),
          child: grafik,
        ),
      ),
    ),
    targetSize: Size(lebar, tinggi),
    // pixelRatio 1: bitmap akhir 700x300 / 600x360 (<1MB) aman untuk
    // batas RemoteViews; pixelRatio 2 membuat sistem membuang gambar.
    pixelRatio: 1,
    delay: const Duration(milliseconds: 60),
  );
  final file = File('${dir.path}/$nama');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
