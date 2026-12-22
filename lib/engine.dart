// Mesin skor & statistik Zona Beladiri.
// Satu skala 0-120% target untuk boxplot dan radar (100 = target).
// Semua fungsi murni dari sesi mentah; tidak ada angka grafik yang disimpan.
import 'dart:math' as math;
import 'models.dart';

/// Nilai gabungan satu sesi dari hasil per set.
double nilaiSesi(List<double> sets, Agregasi agregasi) {
  if (sets.isEmpty) return 0;
  switch (agregasi) {
    case Agregasi.total:
      return sets.reduce((a, b) => a + b);
    case Agregasi.terbaikBesar:
      return sets.reduce(math.max);
    case Agregasi.terbaikKecil:
      return sets.reduce(math.min);
  }
}

/// Skor persen target, dibatasi 0-120.
/// Plank/kuda-kuda (makin besar bagus) TIDAK dibalik.
/// Sprint/reaksi (makin kecil bagus) dibalik lewat target/nilai.
double skorPersen({
  required List<double> sets,
  required Agregasi agregasi,
  required Arah arah,
  required double target,
}) {
  final nilai = nilaiSesi(sets, agregasi);
  if (nilai <= 0 || target <= 0) return 0;
  final raw = arah == Arah.makinBesarBagus
      ? nilai / target * 100
      : target / nilai * 100;
  return raw.clamp(0, 120).toDouble();
}

double skorSesi(Sesi s) => skorPersen(
    sets: s.sets, agregasi: s.agregasi, arah: s.arah, target: s.target);

/// Penjelasan rumus yang bisa diperiksa orang tua.
String rumusSesi(Sesi s) {
  final nilai = nilaiSesi(s.sets, s.agregasi);
  final setsTxt = s.sets.map(fmtAngka).join(' + ');
  if (s.agregasi == Agregasi.total) {
    return '$setsTxt = ${fmtAngka(nilai)} ${s.satuan} dari target '
        '${s.level.label} ${fmtAngka(s.target)} ${s.satuan} '
        '= ${skorSesi(s).round()}%';
  }
  final kata = s.agregasi == Agregasi.terbaikKecil ? 'tercepat' : 'terbaik';
  return '$kata ${fmtAngka(nilai)} ${s.satuan}, target ${s.level.label} '
      '${fmtAngka(s.target)} ${s.satuan} = ${skorSesi(s).round()}%';
}

String fmtAngka(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(2).replaceAll('.', ',').replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r',$'), '');
}

/// Kuantil dengan interpolasi linear (metode umum, bukan ambil indeks kasar).
double kuantil(List<double> terurut, double q) {
  if (terurut.isEmpty) return 0;
  if (terurut.length == 1) return terurut.first;
  final pos = q * (terurut.length - 1);
  final bawah = pos.floor();
  final atas = pos.ceil();
  if (bawah == atas) return terurut[bawah];
  final frac = pos - bawah;
  return terurut[bawah] * (1 - frac) + terurut[atas] * frac;
}

double median(List<double> data) {
  if (data.isEmpty) return 0;
  final t = [...data]..sort();
  return kuantil(t, 0.5); // genap = rata-rata dua tengah
}

class BoxStat {
  final List<double> skor; // semua skor sesi komponen ini, urut waktu
  final double min, q1, median, q3, max, whiskerBawah, whiskerAtas;
  final List<double> outlier;
  final double terakhir;
  final double? rataTimLain;
  final int nTimLain;
  const BoxStat({
    required this.skor,
    required this.min,
    required this.q1,
    required this.median,
    required this.q3,
    required this.max,
    required this.whiskerBawah,
    required this.whiskerAtas,
    required this.outlier,
    required this.terakhir,
    required this.rataTimLain,
    required this.nTimLain,
  });
  int get n => skor.length;
  bool get cukup => n >= 5; // di bawah 5 sesi: titik saja, bukan box palsu
}

BoxStat hitungBox(List<double> skorUrutWaktu,
    {double? rataTimLain, int nTimLain = 0}) {
  if (skorUrutWaktu.isEmpty) {
    return BoxStat(
        skor: const [], min: 0, q1: 0, median: 0, q3: 0, max: 0,
        whiskerBawah: 0, whiskerAtas: 0, outlier: const [], terakhir: 0,
        rataTimLain: rataTimLain, nTimLain: nTimLain);
  }
  final t = [...skorUrutWaktu]..sort();
  final q1 = kuantil(t, 0.25);
  final med = kuantil(t, 0.5);
  final q3 = kuantil(t, 0.75);
  final iqr = q3 - q1;
  final batasBawah = q1 - 1.5 * iqr;
  final batasAtas = q3 + 1.5 * iqr;
  final dalam = t.where((v) => v >= batasBawah && v <= batasAtas).toList();
  final outlier = t.where((v) => v < batasBawah || v > batasAtas).toList();
  return BoxStat(
    skor: skorUrutWaktu,
    min: t.first,
    q1: q1,
    median: med,
    q3: q3,
    max: t.last,
    whiskerBawah: dalam.isEmpty ? t.first : dalam.first,
    whiskerAtas: dalam.isEmpty ? t.last : dalam.last,
    outlier: outlier,
    terakhir: skorUrutWaktu.last,
    rataTimLain: rataTimLain,
    nTimLain: nTimLain,
  );
}

/// Rata-rata berbobot 5 sesi terakhir; terbaru bobot paling besar (5,4,3,2,1).
double? radarBerbobot(List<double> skorUrutWaktu) {
  if (skorUrutWaktu.isEmpty) return null;
  final ambil = skorUrutWaktu.length <= 5
      ? skorUrutWaktu
      : skorUrutWaktu.sublist(skorUrutWaktu.length - 5);
  var total = 0.0, bobotTotal = 0.0;
  for (var i = 0; i < ambil.length; i++) {
    final bobot = (i + 1).toDouble(); // paling baru = bobot terbesar
    total += ambil[i] * bobot;
    bobotTotal += bobot;
  }
  return total / bobotTotal;
}


// ===== Skor Biometrik & Peringkat =====
// Rumus disepakati Wingchun 2026-12-22:
// Skor Biometrik = (Nilai Boxplot + Nilai Radar) / 2.
// Nilai Boxplot = rata-rata median komponen boxplot yang ada datanya.
// Nilai Radar = rata-rata dimensi radar yang ada datanya; tiap dimensi
// dari 5 sesi terakhir berbobot waktu 1..5 (terbaru terberat).
// Klasifikasi utama (pertama) bobot 1,0, pendamping bobot 0,5; poin yang
// kena utama+pendamping sekaligus memakai bobot terbesar, sekali saja.
// Tiap skor sesi dibatasi maks 100 untuk skor gabungan (grafik tetap
// 0-120). Skor tampil hanya bila >=4/7 komponen boxplot dan >=5/10
// dimensi radar terisi; di bawah itu Data Belum Cukup, tanpa angka.
const String kRumusSkorBiometrik =
    'Skor Biometrik = (Nilai Boxplot + Nilai Radar) / 2. '
    'Nilai Boxplot adalah rata-rata median komponen boxplot yang ada '
    'datanya. Nilai Radar adalah rata-rata dimensi radar yang ada '
    'datanya, tiap dimensi dari 5 sesi terakhir berbobot 1 sampai 5 '
    '(terbaru terberat). Klasifikasi utama berbobot 1,0 dan pendamping '
    '0,5. Tiap komponen dibatasi maksimal 100. Skor tampil bila minimal '
    '4 dari 7 komponen boxplot dan 5 dari 10 dimensi radar terisi. '
    'Peringkat dihitung di antara murid yang datanya cukup, skor '
    'tertinggi peringkat 1; skor persen target level masing-masing '
    'sehingga sebanding antarlevel.';

class SkorBiometrik {
  final double? nilaiBox; // null bila belum ada komponen terisi
  final double? nilaiRadar; // null bila belum ada dimensi terisi
  final double? skor; // null bila data belum cukup
  final List<double?> medianBox; // 7 komponen, null = belum ada data
  final List<double?> nilaiDimensiRadar; // 10 dimensi, null = kosong
  final int komponenBoxTerisi;
  final int dimensiRadarTerisi;
  final String utama; // klasifikasi utama latihan sesi terakhir
  final List<String> pendamping; // klasifikasi pendamping sesi terakhir
  const SkorBiometrik({
    required this.nilaiBox,
    required this.nilaiRadar,
    required this.skor,
    required this.medianBox,
    required this.nilaiDimensiRadar,
    required this.komponenBoxTerisi,
    required this.dimensiRadarTerisi,
    required this.utama,
    required this.pendamping,
  });
  bool get cukup => skor != null;
  String get pendampingTeks =>
      pendamping.isEmpty ? '—' : pendamping.join(', ');
}

class PeringkatBiometrik {
  final String atletId;
  final SkorBiometrik detail;
  final int peringkat; // 1 = tertinggi, seri = peringkat sama
  final int totalMurid; // murid yang datanya cukup
  const PeringkatBiometrik({
    required this.atletId,
    required this.detail,
    required this.peringkat,
    required this.totalMurid,
  });
  double get skor => detail.skor!;
}

/// Bobot klasifikasi per poin grafik satu sesi: utama 1,0, pendamping
/// 0,5. Poin yang kena lebih dari sekali memakai bobot terbesar.
Map<int, double> _bobotPoin(Sesi s, int indeksPeta) {
  final hasil = <int, double>{};
  for (var i = 0; i < s.daftarKlasifikasi.length; i++) {
    final poin = petaKlasifikasi(s.daftarKlasifikasi[i])[indeksPeta];
    final bobot = i == 0 ? 1.0 : 0.5;
    if (bobot > (hasil[poin] ?? 0)) hasil[poin] = bobot;
  }
  return hasil;
}

/// Median berbobot: nilai terkecil yang bobot kumulatifnya mencapai
/// separuh total bobot. Nilai dibatasi maks 100 oleh pemanggil.
double? _medianBerbobot(List<List<double>> nilaiBobot) {
  if (nilaiBobot.isEmpty) return null;
  final t = [...nilaiBobot]..sort((a, b) => a[0].compareTo(b[0]));
  final totalBobot = t.fold<double>(0, (a, e) => a + e[1]);
  var kumulatif = 0.0;
  for (final e in t) {
    kumulatif += e[1];
    if (kumulatif >= totalBobot / 2) return e[0];
  }
  return t.last[0];
}

double _cap100(double v) => v > 100 ? 100 : v;

/// Skor biometrik satu murid dari sesi mentahnya sendiri.
SkorBiometrik hitungSkorBiometrik(List<Sesi> sesiAtlet) {
  final sesi = _urut(sesiAtlet);
  final perBox = List.generate(7, (_) => <List<double>>[]);
  final perRadar = List.generate(10, (_) => <List<double>>[]);
  for (final s in sesi) {
    final nilai = _cap100(skorSesi(s));
    _bobotPoin(s, 0).forEach((poin, bobot) {
      perBox[poin].add([nilai, bobot]);
    });
    _bobotPoin(s, 1).forEach((poin, bobot) {
      perRadar[poin].add([nilai, bobot]);
    });
  }
  final medianBox =
      List<double?>.generate(7, (i) => _medianBerbobot(perBox[i]));
  final nilaiDimensi = List<double?>.generate(10, (i) {
    final semua = perRadar[i];
    if (semua.isEmpty) return null;
    final ambil =
        semua.length <= 5 ? semua : semua.sublist(semua.length - 5);
    var total = 0.0, bobotTotal = 0.0;
    for (var j = 0; j < ambil.length; j++) {
      // Bobot waktu 1..5 (terbaru terberat) x bobot klasifikasi.
      final bobot = (j + 1) * ambil[j][1];
      total += ambil[j][0] * bobot;
      bobotTotal += bobot;
    }
    return total / bobotTotal;
  });
  final boxTerisi = medianBox.whereType<double>().toList();
  final radarTerisi = nilaiDimensi.whereType<double>().toList();
  final nilaiBox = boxTerisi.isEmpty
      ? null
      : boxTerisi.reduce((a, b) => a + b) / boxTerisi.length;
  final nilaiRadar = radarTerisi.isEmpty
      ? null
      : radarTerisi.reduce((a, b) => a + b) / radarTerisi.length;
  final cukup = boxTerisi.length >= 4 && radarTerisi.length >= 5;
  final terakhir = sesi.isEmpty ? null : sesi.last;
  return SkorBiometrik(
    nilaiBox: nilaiBox,
    nilaiRadar: nilaiRadar,
    skor: cukup ? (nilaiBox! + nilaiRadar!) / 2 : null,
    medianBox: medianBox,
    nilaiDimensiRadar: nilaiDimensi,
    komponenBoxTerisi: boxTerisi.length,
    dimensiRadarTerisi: radarTerisi.length,
    utama: terakhir == null || terakhir.daftarKlasifikasi.isEmpty
        ? '—'
        : terakhir.daftarKlasifikasi.first,
    pendamping: terakhir == null || terakhir.daftarKlasifikasi.length < 2
        ? const []
        : terakhir.daftarKlasifikasi.sublist(1),
  );
}

/// Peringkat semua murid yang skor biometriknya cukup data.
/// Skor tertinggi peringkat 1; skor sama peringkat sama (competition
/// ranking). Murid data belum cukup tidak masuk hasil.
Map<String, PeringkatBiometrik> hitungPeringkatBiometrik(
    List<Atlet> daftarAtlet, List<Sesi> semuaSesi) {
  final detail = <String, SkorBiometrik>{};
  for (final a in daftarAtlet) {
    final d =
        hitungSkorBiometrik(semuaSesi.where((s) => s.atletId == a.id).toList());
    if (d.cukup) detail[a.id] = d;
  }
  final hasil = <String, PeringkatBiometrik>{};
  for (final e in detail.entries) {
    final lebihTinggi =
        detail.values.where((d) => d.skor! > e.value.skor! + 1e-9).length;
    hasil[e.key] = PeringkatBiometrik(
      atletId: e.key,
      detail: e.value,
      peringkat: lebihTinggi + 1,
      totalMurid: detail.length,
    );
  }
  return hasil;
}

class ProfilAtlet {
  final List<BoxStat> box; // 7 komponen
  final List<double?> radar; // 10 dimensi, null = belum ada data
  final List<double?> radarTimLain;
  final int nTimLain;
  final List<List<Sesi>> sesiPerBox;
  final Sesi? sesiTerakhir;
  final double? tren; // selisih rata-rata 3 terakhir vs 3 sebelumnya
  final int totalSesi;
  const ProfilAtlet({
    required this.box,
    required this.radar,
    required this.radarTimLain,
    required this.nTimLain,
    required this.sesiPerBox,
    required this.sesiTerakhir,
    required this.tren,
    required this.totalSesi,
  });

  int? get dimensiTerkuat {
    int? best;
    for (var i = 0; i < radar.length; i++) {
      final v = radar[i];
      if (v != null && (best == null || v > radar[best]!)) best = i;
    }
    return best;
  }

  int? get dimensiTerlemah {
    int? worst;
    for (var i = 0; i < radar.length; i++) {
      final v = radar[i];
      if (v != null && (worst == null || v < radar[worst]!)) worst = i;
    }
    return worst;
  }
}

List<Sesi> _urut(List<Sesi> s) => [...s]
  ..sort((a, b) => a.tanggal.compareTo(b.tanggal));

/// Profil lengkap satu atlet, dihitung dari sesi mentah semua atlet
/// (tim lain = atlet selain dirinya, n ditampilkan apa adanya).
ProfilAtlet hitungProfil(String atletId, List<Sesi> semuaSesi) {
  final mine = _urut(semuaSesi.where((s) => s.atletId == atletId).toList());
  final others = semuaSesi.where((s) => s.atletId != atletId).toList();
  final atletLain = others.map((s) => s.atletId).toSet().length;

  final sesiPerBox = List.generate(7, (_) => <Sesi>[]);
  final skorPerRadar = List.generate(10, (_) => <double>[]);
  for (final s in mine) {
    for (final b in poinBoxDariDaftar(s.daftarKlasifikasi)) {
      sesiPerBox[b].add(s);
    }
    for (final r in poinRadarDariDaftar(s.daftarKlasifikasi)) {
      skorPerRadar[r].add(skorSesi(s));
    }
  }

  // Rata-rata tim lain per komponen box: rata-rata skor terakhir tiap atlet lain.
  double? rataBoxTim(int boxIdx) {
    final perAtlet = <String, Sesi>{};
    for (final s in _urut(others)) {
      if (poinBoxDariDaftar(s.daftarKlasifikasi).contains(boxIdx)) {
        perAtlet[s.atletId] = s;
      }
    }
    if (perAtlet.isEmpty) return null;
    final vals = perAtlet.values.map(skorSesi).toList();
    return vals.reduce((a, b) => a + b) / vals.length;
  }

  int nBoxTim(int boxIdx) => others
      .where((s) => poinBoxDariDaftar(s.daftarKlasifikasi).contains(boxIdx))
      .map((s) => s.atletId)
      .toSet()
      .length;

  final box = List.generate(
      7,
      (i) => hitungBox(sesiPerBox[i].map(skorSesi).toList(),
          rataTimLain: rataBoxTim(i), nTimLain: nBoxTim(i)));

  final radar = List.generate(10, (i) => radarBerbobot(skorPerRadar[i]));

  // Radar tim lain: rata-rata nilai radar tiap atlet lain yang punya data.
  final radarTim = List<double?>.generate(10, (dim) {
    final perAtlet = <String, List<double>>{};
    for (final s in _urut(others)) {
      if (poinRadarDariDaftar(s.daftarKlasifikasi).contains(dim)) {
        perAtlet.putIfAbsent(s.atletId, () => []).add(skorSesi(s));
      }
    }
    final vals = perAtlet.values
        .map(radarBerbobot)
        .whereType<double>()
        .toList();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a + b) / vals.length;
  });

  double? tren;
  if (mine.length >= 4) {
    final skor = mine.map(skorSesi).toList();
    final akhir = skor.sublist(skor.length - 3);
    final awalCount = math.min(3, skor.length - 3);
    final awal = skor.sublist(skor.length - 3 - awalCount, skor.length - 3);
    tren = akhir.reduce((a, b) => a + b) / akhir.length -
        awal.reduce((a, b) => a + b) / awal.length;
  }

  return ProfilAtlet(
    box: box,
    radar: radar,
    radarTimLain: radarTim,
    nTimLain: atletLain,
    sesiPerBox: sesiPerBox,
    sesiTerakhir: mine.isEmpty ? null : mine.last,
    tren: tren,
    totalSesi: mine.length,
  );
}

/// Parse input per set "20, 18, 15" (koma pemisah set; desimal pakai titik
/// atau koma desimal bila hanya satu angka, mis. "3,4").
List<double>? parseSets(String teks) {
  final t = teks.trim();
  if (t.isEmpty) return null;
  // Satu angka desimal koma: "3,4" -> 3.4 (bukan dua set 3 dan 4).
  if (RegExp(r'^\d+,\d{1,2}$').hasMatch(t)) {
    final v = double.tryParse(t.replaceAll(',', '.'));
    return (v != null && v > 0) ? [v] : null;
  }
  final parts = t.split(RegExp(r'[,\s;]+')).where((p) => p.isNotEmpty);
  final hasil = <double>[];
  for (final p in parts) {
    final v = double.tryParse(p.replaceAll(',', '.'));
    if (v == null || v <= 0) return null;
    hasil.add(v);
  }
  return hasil.isEmpty ? null : hasil;
}

/// Info penurunan antar-set untuk pratinjau (hanya agregasi total).
double? penurunanSet(List<double> sets) {
  if (sets.length < 2 || sets.first <= 0) return null;
  return (1 - sets.last / sets.first) * 100;
}

// ===== Review grafik: input -> proses -> progres -> cara capai target =====
// Bahasa sederhana untuk orang tua, dihitung dari sesi mentah yang sama.
// Perkiraan hanya diberikan bila tren datanya cukup; selain itu jujur
// dinyatakan data belum cukup, tidak dikarang.
class ReviewAtlet {
  final String input;
  final String proses;
  final String progres;
  final String capaiTarget;
  final String ringkasWidget; // 1 baris terpenting untuk widget
  const ReviewAtlet({
    required this.input,
    required this.proses,
    required this.progres,
    required this.capaiTarget,
    required this.ringkasWidget,
  });
}

String _tglSingkat(DateTime t) => '${t.day}/${t.month}/${t.year}';

ReviewAtlet buatReview({
  required ProfilAtlet profil,
  required List<Sesi> sesiAtlet,
  required List<Latihan> master,
}) {
  final sesi = _urut(sesiAtlet);
  if (sesi.isEmpty) {
    const belum = 'Belum ada sesi tercatat. Input sesi pertama agar review '
        'terbentuk dari data nyata.';
    return const ReviewAtlet(
      input: belum,
      proses: belum,
      progres: belum,
      capaiTarget:
          'Mulai dari satu latihan dasar 2-3 kali seminggu, naik bertahap '
          'sekitar 5-10% per minggu.',
      ringkasWidget: 'Belum ada sesi · tap + untuk input',
    );
  }

  // INPUT: sesi terakhir + latihan paling sering.
  final terakhir = sesi.last;
  final hitungLatihan = <String, int>{};
  for (final s in sesi) {
    hitungLatihan[s.namaLatihan] = (hitungLatihan[s.namaLatihan] ?? 0) + 1;
  }
  final tersering = hitungLatihan.entries.reduce(
      (a, b) => b.value > a.value ? b : a);
  final input = 'Sesi terakhir ${terakhir.namaLatihan} '
      '${skorSesi(terakhir).round()}% (${_tglSingkat(terakhir.tanggal)}). '
      'Latihan paling sering: ${tersering.key} (${tersering.value}x). '
      'Total ${sesi.length} sesi tercatat.';

  // PROSES: konsistensi (lebar IQR komponen yang cukup data), tren
  // sesi terakhir dibanding nilai tengah komponennya.
  final iqrCukup = profil.box
      .where((b) => b.cukup)
      .map((b) => b.q3 - b.q1)
      .toList();
  String konsistensi;
  if (iqrCukup.isEmpty) {
    konsistensi = 'Konsistensi belum bisa dinilai: belum ada komponen '
        'dengan minimal 5 sesi.';
  } else {
    final rataIqr = iqrCukup.reduce((a, b) => a + b) / iqrCukup.length;
    final kata = rataIqr <= 15
        ? 'stabil'
        : rataIqr <= 30
            ? 'cukup stabil'
            : 'masih naik-turun';
    konsistensi = 'Hasil latihan tergolong $kata '
        '(sebaran tengah rata-rata ${rataIqr.round()} poin).';
  }
  final boxTerakhir = profil.box[poinBoxDariDaftar(terakhir.daftarKlasifikasi).first];
  final vsMedian = skorSesi(terakhir) - boxTerakhir.median;
  final trenTxt = boxTerakhir.n < 3
      ? 'Sesi terakhir belum cukup pembanding untuk dinilai trennya.'
      : 'Sesi terakhir ${vsMedian >= 0 ? 'di atas' : 'di bawah'} nilai '
          'tengah komponennya sebesar ${vsMedian.abs().round()} poin.';
  final proses = '$konsistensi $trenTxt';

  // PROGRES: terkuat/terlemah radar + perubahan vs periode sebelumnya.
  final kuat = profil.dimensiTerkuat;
  final lemah = profil.dimensiTerlemah;
  final progresBuf = StringBuffer();
  if (kuat != null) {
    progresBuf.write('Terkuat ${kDimensiRadar[kuat]} '
        '${profil.radar[kuat]!.round()}% dari target. ');
  }
  if (lemah != null && lemah != kuat) {
    progresBuf.write('Terlemah ${kDimensiRadar[lemah]} '
        '${profil.radar[lemah]!.round()}% dari target. ');
  }
  if (profil.tren == null) {
    progresBuf.write('Perubahan antar-periode belum bisa dinilai '
        '(data belum cukup).');
  } else {
    progresBuf.write('Dibanding periode sebelumnya, rata-rata skor '
        '${profil.tren! >= 0 ? 'naik' : 'turun'} '
        '${profil.tren!.abs().round()} poin.');
  }

  // CARA CAPAI TARGET: kekurangan poin dimensi terlemah, latihan master
  // terkait, kenaikan bertahap, perkiraan sesi hanya bila tren cukup.
  String capai;
  String ringkas;
  if (lemah == null) {
    capai = 'Belum ada dimensi terukur. Lengkapi sesi beberapa komponen '
        'dulu agar target berikutnya jelas.';
    ringkas = 'Fokus: lengkapi sesi komponen dasar';
  } else {
    final skorLemah = profil.radar[lemah]!;
    final kurang = math.max(0, 100 - skorLemah);
    final kandidat = master
        .where((l) => poinRadarDariDaftar(l.daftarKlasifikasi).contains(lemah))
        .toList();
    final namaLatihan = kandidat.isEmpty
        ? 'latihan komponen ${kDimensiRadar[lemah]}'
        : kandidat.first.nama;
    if (kurang <= 0) {
      capai = '${kDimensiRadar[lemah]} sudah mencapai target '
          '(${skorLemah.round()}%). Pertahankan dengan $namaLatihan '
          '1-2 kali seminggu, lalu naikkan target level berikutnya '
          'bila pelatih menilai siap.';
      ringkas = 'Target ${kDimensiRadar[lemah]} tercapai · pertahankan';
    } else {
      // Tren skor dimensi terlemah: kemiringan sesi terakhir (maks 8).
      final skorDim = sesi
          .where((s) => poinRadarDariDaftar(s.daftarKlasifikasi).contains(lemah))
          .map(skorSesi)
          .toList();
      String perkiraan;
      if (skorDim.length < 5) {
        perkiraan = 'Perkiraan berapa sesi lagi mencapai target belum '
            'bisa dihitung: data dimensi ini baru ${skorDim.length} sesi '
            '(perlu minimal 5).';
      } else {
        final ambil = skorDim.length <= 8
            ? skorDim
            : skorDim.sublist(skorDim.length - 8);
        final n = ambil.length;
        final rataX = (n - 1) / 2;
        final rataY = ambil.reduce((a, b) => a + b) / n;
        var pembilang = 0.0, penyebut = 0.0;
        for (var i = 0; i < n; i++) {
          pembilang += (i - rataX) * (ambil[i] - rataY);
          penyebut += (i - rataX) * (i - rataX);
        }
        final slope = penyebut == 0 ? 0.0 : pembilang / penyebut;
        if (slope <= 0.5) {
          perkiraan = 'Tren dimensi ini belum naik cukup jelas untuk '
              'memperkirakan kapan target tercapai; fokus dulu pada '
              'konsistensi latihannya.';
        } else {
          final est = (kurang / slope).ceil();
          perkiraan = 'Bila kenaikan terakhir berlanjut '
              '(sekitar ${slope.toStringAsFixed(1).replaceAll('.', ',')} '
              'poin per sesi), target diperkirakan tercapai dalam '
              'kurang lebih $est sesi lagi. Ini perkiraan dari data, '
              'bukan janji.';
        }
      }
      capai = 'Kekurangan ke target: ${kurang.round()} poin pada '
          '${kDimensiRadar[lemah]}. Langkah berikutnya: $namaLatihan '
          '2-3 kali seminggu, naikkan beban/hasil bertahap sekitar '
          '5-10% per minggu, istirahat cukup antar-sesi. $perkiraan';
      ringkas = 'Fokus ${kDimensiRadar[lemah]} ${skorLemah.round()}% · '
          '$namaLatihan 2-3x/minggu, naik 5-10%';
    }
  }

  return ReviewAtlet(
    input: input,
    proses: proses,
    progres: progresBuf.toString().trim(),
    capaiTarget: capai,
    ringkasWidget: ringkas,
  );
}
