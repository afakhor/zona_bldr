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
    final p = petaKlasifikasi(s.klasifikasi);
    sesiPerBox[p[0]].add(s);
    skorPerRadar[p[1]].add(skorSesi(s));
  }

  // Rata-rata tim lain per komponen box: rata-rata skor terakhir tiap atlet lain.
  double? rataBoxTim(int boxIdx) {
    final perAtlet = <String, Sesi>{};
    for (final s in _urut(others)) {
      if (petaKlasifikasi(s.klasifikasi)[0] == boxIdx) perAtlet[s.atletId] = s;
    }
    if (perAtlet.isEmpty) return null;
    final vals = perAtlet.values.map(skorSesi).toList();
    return vals.reduce((a, b) => a + b) / vals.length;
  }

  int nBoxTim(int boxIdx) => others
      .where((s) => petaKlasifikasi(s.klasifikasi)[0] == boxIdx)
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
      if (petaKlasifikasi(s.klasifikasi)[1] == dim) {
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
