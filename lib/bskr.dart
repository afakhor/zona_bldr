// Kata kunci .bskr: backup/upload file resmi Zona Beladiri.
// Isi file JSON berpenanda magic+app+format agar file salah ditolak
// dengan pesan jelas, bukan diam. Data = atlet, master latihan
// (multi-klasifikasi), sesi mentah, tema, murid tampil widget.
import 'dart:convert';
import 'models.dart';

const kBskrMagic = 'BSKR';
const kBskrApp = 'zona_beladiri';
const kBskrFormat = 1;

class IsiBskr {
  final List<Atlet> atlet;
  final List<Latihan> latihan;
  final List<Sesi> sesi;
  final String temaId;
  final String? atletTerpilihId;
  final String? latihanTerakhirId;
  final DateTime? dibuat;
  const IsiBskr({
    required this.atlet,
    required this.latihan,
    required this.sesi,
    required this.temaId,
    this.atletTerpilihId,
    this.latihanTerakhirId,
    this.dibuat,
  });
}

String namaFileBskr(DateTime t) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return 'backup_zona_${t.year}${dua(t.month)}${dua(t.day)}_'
      '${dua(t.hour)}${dua(t.minute)}.bskr';
}

String tulisBskr(IsiBskr isi, {DateTime? sekarang}) {
  return jsonEncode({
    'magic': kBskrMagic,
    'app': kBskrApp,
    'format': kBskrFormat,
    'dibuat': (sekarang ?? DateTime.now()).toIso8601String(),
    'data': {
      'version': 2,
      'atlet': isi.atlet.map((a) => a.toJson()).toList(),
      'latihan': isi.latihan.map((l) => l.toJson()).toList(),
      'sesi': isi.sesi.map((s) => s.toJson()).toList(),
      'tema': isi.temaId,
      'atletTerpilih': isi.atletTerpilihId,
      'latihanTerakhir': isi.latihanTerakhirId,
    },
  });
}

/// Membaca file .bskr. File salah/rusak -> FormatException berpesan
/// jelas; tidak pernah mengembalikan data setengah jadi.
IsiBskr bacaBskr(String teks) {
  dynamic decoded;
  try {
    decoded = jsonDecode(teks.trim());
  } catch (_) {
    throw const FormatException(
        'File ini bukan backup .bskr Zona Beladiri (isi tidak terbaca).');
  }
  if (decoded is! Map || decoded['magic'] != kBskrMagic) {
    throw const FormatException(
        'File ini bukan backup .bskr (penanda BSKR tidak ada).');
  }
  if (decoded['app'] != kBskrApp) {
    throw FormatException(
        'File .bskr ini milik aplikasi lain (${decoded['app']}), bukan Zona Beladiri.');
  }
  if (decoded['format'] != kBskrFormat) {
    throw FormatException(
        'Format .bskr versi ${decoded['format']} belum didukung aplikasi ini.');
  }
  final data = decoded['data'];
  if (data is! Map || data['version'] != 2) {
    throw const FormatException('Isi backup .bskr rusak atau tidak lengkap.');
  }
  try {
    final d = Map<String, dynamic>.from(data);
    List<T> daftar<T>(String kunci, T Function(Map<String, dynamic>) baca) =>
        ((d[kunci] as List?) ?? [])
            .map((e) => baca(Map<String, dynamic>.from(e as Map)))
            .toList();
    final latihan = daftar('latihan', Latihan.fromJson);
    if (latihan.isNotEmpty) lengkapiMasterBawaan(latihan);
    return IsiBskr(
      atlet: daftar('atlet', Atlet.fromJson),
      latihan: latihan.isEmpty ? latihanBawaan() : latihan,
      sesi: daftar('sesi', Sesi.fromJson),
      temaId: (d['tema'] ?? 'blended-bright').toString(),
      atletTerpilihId: d['atletTerpilih']?.toString(),
      latihanTerakhirId: d['latihanTerakhir']?.toString(),
      dibuat: DateTime.tryParse(decoded['dibuat']?.toString() ?? ''),
    );
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Isi backup .bskr rusak atau tidak lengkap.');
  }
}
