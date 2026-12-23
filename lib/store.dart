// Penyimpanan Zona Beladiri: sesi mentah adalah satu-satunya sumber kebenaran.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bskr.dart';
import 'models.dart';

const _kDataBaru = 'zona_bldr_v2';
const _kDataLama = 'data_atlet_coach';
const _kTema = 'zona_bldr_tema';
const _kAtletTerpilih = 'zona_bldr_atlet';
const _kLatihanTerakhir = 'zona_bldr_latihan_terakhir';

class AppStore extends ChangeNotifier {
  List<Atlet> atlet = [];
  List<Latihan> latihan = latihanBawaan();
  List<Sesi> sesi = [];
  String? atletTerpilihId;
  String? latihanTerakhirId;
  String temaId = 'blended-bright';
  bool siap = false;

  /// Dipanggil setiap data berubah agar widget homescreen ikut segar.
  Future<void> Function(AppStore)? onBerubah;

  Atlet? get atletTerpilih {
    for (final a in atlet) {
      if (a.id == atletTerpilihId) return a;
    }
    return atlet.isEmpty ? null : atlet.first;
  }

  List<Sesi> sesiAtlet(String atletId) =>
      sesi.where((s) => s.atletId == atletId).toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

  Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    temaId = prefs.getString(_kTema) ?? 'blended-bright';
    atletTerpilihId = prefs.getString(_kAtletTerpilih);
    latihanTerakhirId = prefs.getString(_kLatihanTerakhir);
    final baru = prefs.getString(_kDataBaru);
    if (baru != null) {
      _bacaV2(jsonDecode(baru) as Map<String, dynamic>);
    } else {
      final lama = prefs.getString(_kDataLama);
      if (lama != null) {
        migrasiLama(jsonDecode(lama));
        await simpan(sinkronWidget: false);
      }
    }
    if (atletTerpilihId == null && atlet.isNotEmpty) {
      atletTerpilihId = atlet.first.id;
    }
    siap = true;
    notifyListeners();
    await onBerubah?.call(this);
  }

  void _bacaV2(Map<String, dynamic> j) {
    atlet = ((j['atlet'] as List?) ?? [])
        .map((e) => Atlet.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final lat = ((j['latihan'] as List?) ?? [])
        .map((e) => Latihan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (lat.isNotEmpty) latihan = lat;
    lengkapiMasterBawaan(latihan);
    sesi = ((j['sesi'] as List?) ?? [])
        .map((e) => Sesi.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Map<String, dynamic> _keV2() => {
        'version': 2,
        'atlet': atlet.map((a) => a.toJson()).toList(),
        'latihan': latihan.map((l) => l.toJson()).toList(),
        'sesi': sesi.map((s) => s.toJson()).toList(),
      };

  String eksporBackup() => jsonEncode(_keV2());

  /// Kata kunci .bskr: seluruh data jadi satu file backup resmi.
  String eksporBskr() => tulisBskr(IsiBskr(
        atlet: atlet,
        latihan: latihan,
        sesi: sesi,
        temaId: temaId,
        atletTerpilihId: atletTerpilihId,
        latihanTerakhirId: latihanTerakhirId,
      ));

  /// Terapkan isi .bskr: ganti data, simpan dulu (termasuk sinkron
  /// widget) baru beri tahu UI — auto-save tidak menimpa hasil restore.
  Future<void> terapkanBskr(IsiBskr isi) async {
    atlet = isi.atlet;
    latihan = isi.latihan;
    sesi = isi.sesi;
    temaId = isi.temaId;
    atletTerpilihId =
        atlet.any((a) => a.id == isi.atletTerpilihId)
            ? isi.atletTerpilihId
            : (atlet.isEmpty ? null : atlet.first.id);
    latihanTerakhirId = isi.latihanTerakhirId;
    await simpan();
    notifyListeners();
  }

  /// Restore format baru (v2) maupun format lama (list murid + riwayat).
  bool imporBackup(String teks) {
    try {
      final decoded = jsonDecode(teks.trim());
      if (decoded is Map && decoded['version'] == 2) {
        _bacaV2(Map<String, dynamic>.from(decoded));
      } else if (decoded is List) {
        atlet = [];
        sesi = [];
        latihan = latihanBawaan();
        migrasiLama(decoded);
      } else {
        return false;
      }
      if (atlet.isNotEmpty &&
          !atlet.any((a) => a.id == atletTerpilihId)) {
        atletTerpilihId = atlet.first.id;
      }
      simpan();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Migrasi format lama: murid + riwayatLatihanKuantitatif/Durasi.
  /// boxData/radarData lama dibuang (dihitung ulang dari sesi).
  /// 'skor' lama = volume total (reps x sets / waktu x sets) -> satu set total.
  void migrasiLama(dynamic decoded) {
    if (decoded is! List) return;
    var nomor = 0;
    for (final item in decoded) {
      if (item is! Map) continue;
      final id = (item['id'] ?? '${++nomor}').toString();
      // Level profil dari tipe pembagi sesi terakhir bila ada.
      Level level = Level.junior;
      for (final kunci in ['riwayatLatihanKuantitatif', 'riwayatLatihanDurasi']) {
        final r = item[kunci];
        if (r is List && r.isNotEmpty && r.last is Map) {
          level = LevelX.dariKode((r.last as Map)['tipePembagi']?.toString());
        }
      }
      atlet.add(Atlet(
          id: id, nama: (item['nama'] ?? 'Atlet').toString(), level: level));
      void konversi(dynamic riwayat, bool isReps) {
        if (riwayat is! List) return;
        for (final e in riwayat) {
          if (e is! Map) continue;
          final volume = (e['skor'] as num?)?.toDouble() ?? 0;
          if (volume <= 0) continue;
          final lvl = LevelX.dariKode(e['tipePembagi']?.toString());
          final nama = (e['jenis'] ?? 'Latihan').toString();
          final klas = normalKlasifikasi((e['klasifikasi'] ?? '').toString());
          final namaKecil = nama.toLowerCase();
          final cepat = namaKecil.contains('sprint') ||
              namaKecil.contains('lari') ||
              namaKecil.contains('reaksi') ||
              klas.contains('REACTION') ||
              klas.contains('REACTIVE');
          sesi.add(Sesi(
            id: 'migrasi-${sesi.length}-${DateTime.now().microsecondsSinceEpoch}',
            atletId: id,
            latihanId: '',
            namaLatihan: nama,
            daftarKlasifikasi: [klas.isEmpty ? 'COORDINATION' : klas],
            satuan: isReps ? 'reps' : 'detik',
            arah: (!isReps && cepat)
                ? Arah.makinKecilBagus
                : Arah.makinBesarBagus,
            agregasi: Agregasi.total,
            // Target lama setara 3 set: reps J45/S75, durasi J180/S270.
            target: isReps
                ? (lvl == Level.junior ? 45 : 75)
                : (lvl == Level.junior ? 180 : 270),
            level: lvl,
            tanggal:
                DateTime.tryParse(e['tanggal']?.toString() ?? '') ?? DateTime.now(),
            sets: [volume],
          ));
        }
      }

      konversi(item['riwayatLatihanKuantitatif'], true);
      konversi(item['riwayatLatihanDurasi'], false);
    }
  }

  Future<void> simpan({bool sinkronWidget = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDataBaru, jsonEncode(_keV2()));
    await prefs.setString(_kTema, temaId);
    if (atletTerpilihId != null) {
      await prefs.setString(_kAtletTerpilih, atletTerpilihId!);
    }
    if (latihanTerakhirId != null) {
      await prefs.setString(_kLatihanTerakhir, latihanTerakhirId!);
    }
    if (sinkronWidget) await onBerubah?.call(this);
  }

  void _berubah() {
    notifyListeners();
    simpan();
  }

  void pilihAtlet(String id) {
    atletTerpilihId = id;
    _berubah();
  }

  void gantiTema(String id) {
    temaId = id;
    _berubah();
  }

  void tambahAtlet(Atlet a) {
    atlet.add(a);
    atletTerpilihId = a.id;
    _berubah();
  }

  void ubahAtlet(Atlet a) => _berubah();

  void hapusAtlet(String id) {
    atlet.removeWhere((a) => a.id == id);
    sesi.removeWhere((s) => s.atletId == id);
    if (atletTerpilihId == id) {
      atletTerpilihId = atlet.isEmpty ? null : atlet.first.id;
    }
    _berubah();
  }

  void tambahSesi(Sesi s) {
    sesi.add(s);
    latihanTerakhirId = s.latihanId;
    atletTerpilihId = s.atletId;
    _berubah();
  }

  void ubahSesi(Sesi s) => _berubah();

  void hapusSesi(String id) {
    sesi.removeWhere((s) => s.id == id);
    _berubah();
  }

  void kembalikanSesi(Sesi s) {
    sesi.add(s);
    _berubah();
  }

  void simpanLatihan(Latihan l) {
    final i = latihan.indexWhere((e) => e.id == l.id);
    if (i >= 0) {
      latihan[i] = l;
    } else {
      latihan.add(l);
    }
    _berubah();
  }

  void hapusLatihan(String id) {
    latihan.removeWhere((l) => l.id == id);
    _berubah();
  }
}
