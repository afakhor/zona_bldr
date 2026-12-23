// Sinkronisasi widget homescreen: grafik digambar LANGSUNG (bukan foto
// tangkap layar) memakai painter yang sama dengan dashboard, dan isi
// widget sama persis dengan dashboard/PDF lewat lib/isi_atlet.dart.
// Snapshot JSON dibaca Kotlin agar tombol atlet dan mode
// Boxplot|Radar|Review|Pola bekerja tanpa membuka aplikasi.
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'charts.dart';
import 'engine.dart';
import 'isi_atlet.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

String _jam(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
String _tgl(DateTime t) => '${t.day}/${t.month}/${t.year}';

Future<void> sinkronWidget(AppStore store) async {
  final tema = temaDariId(store.temaId);
  final peringkatSemua = hitungPeringkatBiometrik(store.atlet, store.sesi);
  final daftar = <Map<String, dynamic>>[];
  String? galat;
  try {
    final dir = await getApplicationSupportDirectory();
    for (final a in store.atlet) {
      final profil = hitungProfil(a.id, store.sesi);
      final isi = buatIsiAtlet(
          profil: profil,
          sesiAtlet: store.sesiAtlet(a.id),
          master: store.latihan);
      // SCALE_UP_MAX: sumber resolusi tinggi (skala 2) agar tetap tajam
      // saat widget ditarik meluas maksimal; Kotlin menskala bitmap
      // memenuhi area grafik widget aktual tanpa gepeng.
      final boxImg = await _gambarLangsung(
          dir,
          'widget_${a.id}_box.png',
          BoxplotPainter(profil.box),
          const Size(380, 300),
          tema.latar);
      final radarImg = await _gambarLangsung(
          dir,
          'widget_${a.id}_radar.png',
          RadarPainter(profil.radar, profil.radarTimLain),
          const Size(380, 320),
          tema.latar);
      final terakhir = profil.sesiTerakhir;
      final peringkat = peringkatSemua[a.id];
      final skorBio =
          peringkat?.detail ?? hitungSkorBiometrik(store.sesiAtlet(a.id));
      daftar.add({
        'id': a.id,
        'nama': a.nama,
        'level': a.level.label,
        'boxImg': boxImg,
        'radarImg': radarImg,
        // Isi sama persis dashboard/PDF, dari sumber yang sama.
        'review': isi.teksReview,
        'pola': isi.teksPola,
        'detail': terakhir == null
            ? 'Belum ada sesi · tap + untuk input'
            : '${terakhir.namaLatihan} ${skorSesi(terakhir).round()}% · '
                '${_tgl(terakhir.tanggal)}',
        'info': isi.pola.ringkasWidget,
        // Skor biometrik + peringkat dari engine yang sama dengan
        // dashboard/PDF. Data belum cukup: skor null, tanpa angka.
        'skor': skorBio.skor?.round(),
        'nilaiBox': skorBio.nilaiBox?.round(),
        'nilaiRadar': skorBio.nilaiRadar?.round(),
        'peringkat': peringkat?.peringkat,
        'totalMurid': peringkat?.totalMurid,
        'utama': skorBio.utama,
        'pendamping': skorBio.pendampingTeks,
      });
    }
  } catch (e) {
    // Kegagalan TIDAK ditelan diam-diam: dicatat dan diteruskan ke
    // widget sebagai placeholder jujur. Aplikasi utama tetap jalan.
    galat = 'Grafik widget gagal digambar: $e';
    debugPrint(galat);
  }
  try {
    final snapshot = {
      'atlet': daftar,
      'terpilihId': store.atletTerpilih?.id,
      'latar':
          '#${tema.latar.value.toRadixString(16).padLeft(8, '0').substring(2)}',
      'update': _jam(DateTime.now()),
      if (galat != null) 'galat': galat,
    };
    await HomeWidget.saveWidgetData<String>('snapshot', jsonEncode(snapshot));
    await HomeWidget.updateWidget(
        name: 'WidgetProvider', androidName: 'WidgetProvider');
  } catch (e) {
    debugPrint('Widget gagal diperbarui: $e');
  }
}

Future<String> _gambarLangsung(Directory dir, String nama,
    CustomPainter painter, Size ukuran, Color latar) async {
  final bytes = await gambarGrafikPng(
      painter: painter, ukuran: ukuran, latar: latar, skala: 3);
  final file = File('${dir.path}/$nama');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
