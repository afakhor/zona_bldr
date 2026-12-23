// Tombol backup/upload .bskr (kata kunci .bskr) untuk navbar awal
// dan Pengaturan. Backup dibagikan sebagai file; upload memilih file,
// menampilkan ringkasan isi, konfirmasi dulu sebelum menimpa data.
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'bskr.dart';
import 'store.dart';

Future<void> backupBskr(BuildContext context, AppStore store) async {
  try {
    final dir = await getTemporaryDirectory();
    final nama = namaFileBskr(DateTime.now());
    final file = File('${dir.path}/$nama');
    await file.writeAsString(store.eksporBskr());
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/octet-stream')],
      text: 'Backup Zona Beladiri (.bskr): ${store.atlet.length} murid, '
          '${store.sesi.length} sesi. Simpan file ini baik-baik.',
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Backup .bskr gagal dibuat: $e')));
    }
  }
}

Future<void> uploadBskr(BuildContext context, AppStore store) async {
  IsiBskr isi;
  try {
    final hasil = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['bskr'],
      withData: true,
    );
    if (hasil == null || hasil.files.isEmpty) return; // batal memilih
    final berkas = hasil.files.single;
    final bytes = berkas.bytes ??
        (berkas.path != null ? await File(berkas.path!).readAsBytes() : null);
    if (bytes == null) {
      throw const FormatException('File .bskr tidak bisa dibaca.');
    }
    isi = bacaBskr(utf8.decode(bytes));
  } on FormatException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
    return;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload .bskr gagal: $e')));
    }
    return;
  }
  if (!context.mounted) return;
  final tanggal = isi.dibuat == null
      ? ''
      : '\nDibuat: ${isi.dibuat!.day}/${isi.dibuat!.month}/${isi.dibuat!.year} '
          '${isi.dibuat!.hour.toString().padLeft(2, '0')}:'
          '${isi.dibuat!.minute.toString().padLeft(2, '0')}';
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Upload Backup .bskr'),
      content: Text(
          'Isi file: ${isi.atlet.length} murid, ${isi.latihan.length} master '
          'latihan, ${isi.sesi.length} sesi.$tanggal\n\n'
          'Data sekarang (${store.atlet.length} murid, ${store.sesi.length} '
          'sesi) akan diganti isi file ini. Lanjutkan?'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal')),
        FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Upload & Ganti Data')),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await store.terapkanBskr(isi);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Upload .bskr berhasil: ${isi.atlet.length} murid, '
              '${isi.sesi.length} sesi. Grafik dan widget mengikuti data baru.')));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload .bskr gagal diterapkan: $e')));
    }
  }
}
