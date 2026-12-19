// Deteksi pola grafik DINAMIS Zona Beladiri.
//
// Katalog gambar Wingchun (36 bentuk boxplot, 24 bentuk radar) adalah
// pola DASAR-nya. Nama pola akhir dirakit dari data atlet itu sendiri:
//   Pola Dasar + Posisi Target + Konsistensi + Tren + Kejadian Khusus
// sehingga kombinasi yang bisa terdeteksi jauh melebihi katalog.
// Semua dihitung dari sesi mentah lewat engine yang sama; data yang
// belum cukup dinyatakan jujur, tidak dikarang jadi pola.
import 'dart:math' as math;
import 'engine.dart';
import 'models.dart';

/// Katalog 36 pola dasar boxplot (dari gambar Wingchun).
const List<String> katalogPolaBox = [
  'Miring Kanan', 'Miring Kiri', 'Simetris', 'Uniform', 'Bimodal',
  'Multimodal', 'J-Shaped', 'Reverse J', 'Heavy-Tailed', 'Degenerate',
  'Ceiling Effect', 'Floor Effect', 'Zero-Inflated', 'U-Shaped',
  'Outlier Atas Saja', 'Sempit / Konsisten', 'Lebar / Tidak Konsisten',
  'Terpotong Atas', 'Outlier Bawah Saja', 'Outlier Dua Sisi',
  'Tanpa Ekor Atas', 'Tanpa Ekor Bawah', 'Median = Q1', 'Median = Q3',
  'Semua Di Atas Target', 'Semua Di Bawah Target', 'Lognormal',
  'Eksponensial', 'Pareto', 'Normal / Bell', 'Platykurtic',
  'Leptokurtic', 'Dua Kelompok Jauh', 'Data Bertangga / Diskrit',
  'Tersensor Kanan', 'Tersensor Kiri',
];

/// Katalog 24 pola dasar radar (dari gambar Wingchun).
const List<String> katalogPolaRadar = [
  'Segitiga Seimbang', 'Segi Empat Seimbang', 'Pentagon Seimbang',
  'Hexagon Seimbang', 'Heptagon Seimbang', 'Octagon Seimbang',
  'Kecil di Tengah', 'Besar Penuh', 'Satu Puncak', 'Satu Lembah',
  'Dua Puncak Berhadapan', 'Dua Puncak Berdekatan', 'Tiga Puncak',
  'Bintang Tajam / Spiky', 'Zigzag Halus', 'Lonjong Vertikal',
  'Lonjong Horizontal', 'Miring Kanan', 'Miring Kiri', 'Berat di Atas',
  'Berat di Bawah', 'Cekung / Berlekuk', 'Hampir Lingkaran',
  'Titik / Nyaris Nol',
];

class PolaHasil {
  final String judul; // mis. 'SPD (Speed)' atau 'Radar 10 Dimensi'
  final String nama; // nama rakitan dinamis
  final String polaDasar;
  final List<String> labelPendamping;
  final String penjelasan;
  final String langkah;
  final List<String> rincian; // angka asal pola, untuk tap-detail
  final bool cukup;
  const PolaHasil({
    required this.judul,
    required this.nama,
    required this.polaDasar,
    required this.labelPendamping,
    required this.penjelasan,
    required this.langkah,
    required this.rincian,
    required this.cukup,
  });
}

class PolaAtlet {
  final List<PolaHasil> box; // per komponen yang berdata
  final PolaHasil radar;
  final String ringkasWidget;
  const PolaAtlet(
      {required this.box, required this.radar, required this.ringkasWidget});
}

String _p(double v) => '${v.round()}%';

double _rata(List<double> d) =>
    d.isEmpty ? 0 : d.reduce((a, b) => a + b) / d.length;

/// Kemiringan tren skor urut waktu (poin per sesi, regresi sederhana).
double _slope(List<double> d) {
  if (d.length < 3) return 0;
  final n = d.length;
  final rataX = (n - 1) / 2;
  final rataY = _rata(d);
  var atas = 0.0, bawah = 0.0;
  for (var i = 0; i < n; i++) {
    atas += (i - rataX) * (d[i] - rataY);
    bawah += (i - rataX) * (i - rataX);
  }
  return bawah == 0 ? 0 : atas / bawah;
}

/// Kelompok nilai yang terpisah celah besar (untuk bimodal/multimodal).
List<List<double>> _kelompok(List<double> terurut, double celahMin) {
  if (terurut.isEmpty) return const [];
  final hasil = <List<double>>[
    [terurut.first]
  ];
  for (var i = 1; i < terurut.length; i++) {
    if (terurut[i] - terurut[i - 1] >= celahMin) {
      hasil.add([terurut[i]]);
    } else {
      hasil.last.add(terurut[i]);
    }
  }
  return hasil;
}

// ============================ BOXPLOT ============================

PolaHasil deteksiPolaBox(BoxStat b, String kode, String namaPanjang) {
  final judul = '$kode ($namaPanjang)';
  if (!b.cukup) {
    return PolaHasil(
      judul: judul,
      nama: 'Data Belum Cukup',
      polaDasar: 'Data Belum Cukup',
      labelPendamping: const [],
      penjelasan: 'Komponen $namaPanjang baru ${b.n} sesi (perlu minimal '
          '5). Belum ada pola yang bisa disebut dengan jujur; titik-titik '
          'sesinya ditampilkan apa adanya.',
      langkah: 'Tambah sesi $namaPanjang sampai minimal 5 agar polanya '
          'terbaca.',
      rincian: ['n = ${b.n} sesi', 'Skor: ${b.skor.map(_p).join(', ')}'],
      cukup: false,
    );
  }

  final t = [...b.skor]..sort();
  final iqr = b.q3 - b.q1;
  final rentang = b.max - b.min;
  final rata = _rata(t);
  final ekorAtas = b.whiskerAtas - b.q3;
  final ekorBawah = b.q1 - b.whiskerBawah;
  final miringKanan = (b.median - b.q1) < (b.q3 - b.median) - 4 ||
      ekorAtas > ekorBawah + 12;
  final miringKiri = (b.q3 - b.median) < (b.median - b.q1) - 4 ||
      ekorBawah > ekorAtas + 12;
  final outlierAtas = b.outlier.where((v) => v > b.q3).length;
  final outlierBawah = b.outlier.where((v) => v < b.q1).length;
  final nol = t.where((v) => v <= 5).length;
  final diCap = t.where((v) => v >= 119.5).length;
  final kelompok = _kelompok(t, 25)
      .where((g) => g.length >= 2)
      .toList();
  final nilaiUnik = t.map((v) => v.round()).toSet().length;
  final tengah = t.where((v) => v > 35 && v < 85).length;
  final rendah = t.where((v) => v <= 35).length;
  final tinggi = t.where((v) => v >= 85).length;

  // --- Pola dasar: keluarga khusus dulu, baru keluarga umum. ---
  String dasar;
  if (rentang <= 1) {
    dasar = 'Degenerate';
  } else if (diCap >= math.max(2, b.n * 0.3)) {
    dasar = 'Tersensor Kanan';
  } else if (nol >= math.max(2, b.n * 0.3) && b.median <= 10) {
    dasar = 'Tersensor Kiri';
  } else if (nol >= b.n * 0.4 && b.max >= 60) {
    dasar = 'Zero-Inflated';
  } else if (b.median >= 108 && b.q1 >= 98) {
    dasar = 'Ceiling Effect';
  } else if (b.median <= 18 && b.q3 <= 30) {
    dasar = 'Floor Effect';
  } else if (kelompok.length >= 3) {
    dasar = 'Multimodal';
  } else if (kelompok.length == 2 &&
      kelompok[1].first - kelompok[0].last >= 35) {
    dasar = 'Dua Kelompok Jauh';
  } else if (kelompok.length == 2) {
    dasar = 'Bimodal';
  } else if (rendah >= b.n * 0.3 && tinggi >= b.n * 0.3 && tengah <= b.n * 0.25) {
    dasar = 'U-Shaped';
  } else if (b.median <= 30 && b.max >= 95 && ekorAtas >= 35) {
    dasar = 'J-Shaped';
  } else if (b.median >= 90 && b.min <= 35 && ekorBawah >= 35) {
    dasar = 'Reverse J';
  } else if (b.max >= 115 && rata > 0 && b.max / (rata * b.n) >= 0.35) {
    dasar = 'Pareto';
  } else if (miringKanan && rata - b.median >= 18 && ekorAtas >= 30) {
    dasar = 'Eksponensial';
  } else if (miringKanan && rata - b.median >= 10 && ekorAtas >= 22) {
    dasar = 'Lognormal';
  } else if (outlierAtas > 0 && outlierBawah > 0) {
    dasar = 'Outlier Dua Sisi';
  } else if (iqr <= 12 && (ekorAtas + ekorBawah) >= 35) {
    dasar = 'Leptokurtic';
  } else if ((ekorAtas + ekorBawah) >= math.max(45, iqr * 1.6)) {
    dasar = 'Heavy-Tailed';
  } else if (nilaiUnik <= 4 && b.n >= 8) {
    dasar = 'Data Bertangga / Diskrit';
  } else if (!miringKanan &&
      !miringKiri &&
      iqr >= 32 &&
      b.outlier.isEmpty &&
      rentang > 0 &&
      iqr / rentang >= 0.55) {
    dasar = 'Platykurtic';
  } else if (!miringKanan &&
      !miringKiri &&
      rentang >= 40 &&
      iqr / rentang >= 0.42 &&
      iqr / rentang <= 0.62 &&
      (rata - b.median).abs() <= 6) {
    dasar = 'Uniform';
  } else if (!miringKanan &&
      !miringKiri &&
      (rata - b.median).abs() <= 5 &&
      (ekorAtas - ekorBawah).abs() <= 10 &&
      iqr >= 10 &&
      iqr <= 32) {
    dasar = 'Normal / Bell';
  } else if (miringKanan) {
    dasar = 'Miring Kanan';
  } else if (miringKiri) {
    dasar = 'Miring Kiri';
  } else {
    dasar = 'Simetris';
  }

  // --- Label pendamping dari katalog yang juga terdeteksi. ---
  final label = <String>[];
  void tambah(String s) {
    if (s != dasar && !label.contains(s)) label.add(s);
  }

  if (b.min >= 100) tambah('Semua Di Atas Target');
  if (b.max < 100) tambah('Semua Di Bawah Target');
  if (b.max < 100 && b.q3 >= b.max - 3 && ekorAtas <= 3) {
    tambah('Terpotong Atas');
  }
  if (outlierAtas > 0 && outlierBawah == 0) tambah('Outlier Atas Saja');
  if (outlierBawah > 0 && outlierAtas == 0) tambah('Outlier Bawah Saja');
  if (outlierAtas > 0 && outlierBawah > 0) tambah('Outlier Dua Sisi');
  if (ekorAtas <= 1) tambah('Tanpa Ekor Atas');
  if (ekorBawah <= 1) tambah('Tanpa Ekor Bawah');
  if ((b.median - b.q1).abs() <= 1.5) tambah('Median = Q1');
  if ((b.q3 - b.median).abs() <= 1.5) tambah('Median = Q3');
  if (iqr <= 12) tambah('Sempit / Konsisten');
  if (iqr >= 30) tambah('Lebar / Tidak Konsisten');
  if (!miringKanan && !miringKiri) tambah('Simetris');

  // --- Pengubah dinamis: posisi target, konsistensi, tren, kejadian. ---
  final posisi = b.min >= 100
      ? 'Semua Di Atas Target'
      : b.median >= 100
          ? 'Median Di Atas Target'
          : b.q3 >= 100
              ? 'Menyentuh Target'
              : 'Di Bawah Target';
  final konsistensi = iqr <= 12
      ? 'Sempit Konsisten'
      : iqr <= 30
          ? 'Cukup Stabil'
          : 'Lebar / Belum Konsisten';
  final slope = _slope(b.skor);
  final tren = slope >= 1.2
      ? 'Tren Naik'
      : slope <= -1.2
          ? 'Tren Turun'
          : 'Tren Datar';
  final kejadian = <String>[];
  if (ekorAtas >= 20 && ekorAtas > ekorBawah + 10) {
    kejadian.add('Ekor Atas Panjang');
  }
  if (ekorBawah >= 20 && ekorBawah > ekorAtas + 10) {
    kejadian.add('Ekor Bawah Panjang');
  }
  if (b.terakhir >= b.q3 && b.terakhir >= 95) {
    kejadian.add('Sesi Terakhir Di Puncak');
  } else if (b.terakhir <= b.q1 && b.terakhir <= b.median - 15) {
    kejadian.add('Sesi Terakhir Di Lembah');
  }

  // Nama rakitan: dasar + kejadian + konsistensi + posisi + tren,
  // tanpa mengulang kata yang sama.
  final bagianNama = <String>[dasar, ...kejadian];
  if (!dasar.contains('Konsisten') && konsistensi != 'Cukup Stabil') {
    bagianNama.add(konsistensi);
  }
  if (!label.contains(posisi) || posisi.startsWith('Median')) {
    bagianNama.add(posisi);
  }
  bagianNama.add(tren);
  final nama = bagianNama.toSet().join(', ');

  // --- Penjelasan cerita latihan atlet dengan angka aslinya. ---
  final ceritaDasar = switch (dasar) {
    'Miring Kanan' || 'Lognormal' || 'Eksponensial' || 'J-Shaped' =>
      'kebanyakan sesi berkumpul di bawah, sesekali melonjak tinggi; '
          'kemampuan puncaknya sudah ada, tapi belum jadi kebiasaan',
    'Miring Kiri' || 'Reverse J' =>
      'kebanyakan sesi sudah tinggi, sesekali jatuh ke bawah; yang '
          'perlu dijaga adalah hari buruknya, bukan hari baiknya',
    'Bimodal' || 'Multimodal' || 'Dua Kelompok Jauh' =>
      'hasilnya berkumpul di dua kubu atau lebih; ada hari yang sangat '
          'bagus dan hari yang jauh tertinggal, belum menyatu',
    'U-Shaped' =>
      'hasilnya menumpuk di dua ujung, tengahnya kosong; atlet ini '
          'antara sangat bagus atau sangat drop, jarang di tengah',
    'Sempit / Konsisten' || 'Leptokurtic' =>
      'hasilnya rapat dan bisa ditebak; fondasi konsistensinya kuat',
    'Ceiling Effect' || 'Tersensor Kanan' =>
      'hasilnya mentok di batas atas skala; target level ini sudah '
          'terlalu mudah dan alat ukurnya kurang tinggi',
    'Floor Effect' || 'Tersensor Kiri' || 'Zero-Inflated' =>
      'hasilnya masih menumpuk di dasar; ini titik awal, bukan vonis, '
          'yang penting sesi berikutnya mulai bergerak',
    'Degenerate' =>
      'semua sesi hasilnya sama persis; tidak ada sebaran sama sekali',
    'Normal / Bell' || 'Simetris' =>
      'sebarannya seimbang di sekitar nilai tengah; ini pola latihan '
          'yang sehat dan mudah dibaca kemajuannya',
    'Uniform' || 'Platykurtic' =>
      'hasilnya menyebar rata tanpa nilai favorit; belum ada standar '
          'yang menetap',
    'Heavy-Tailed' || 'Pareto' =>
      'ada sesi-sesi ekstrem yang jauh dari kebiasaannya; satu hari '
          'luar biasa mendominasi gambar',
    _ => 'sebarannya terbaca dari angka-angka di bawah',
  };
  final penjelasan = 'Pola $namaPanjang: $ceritaDasar. Sebaran tengah '
      '${_p(b.q1)}–${_p(b.q3)}, nilai tengah ${_p(b.median)}, '
      'terendah ${_p(b.min)}, tertinggi ${_p(b.max)} dari ${b.n} sesi. '
      'Sesi terakhir ${_p(b.terakhir)}.';
  final langkah = b.median >= 100
      ? 'Pertahankan $namaPanjang 1–2x seminggu; pertimbangkan naik '
          'level/target bila pelatih menilai siap.'
      : 'Fokus $namaPanjang: latihan komponen ini 2–3x seminggu, naik '
          'bertahap 5–10%, kejar nilai tengahnya dulu ke 100% '
          '(kurang ${(100 - b.median).round()} poin), bukan hanya '
          'puncaknya.';

  return PolaHasil(
    judul: judul,
    nama: nama,
    polaDasar: dasar,
    labelPendamping: label,
    penjelasan: penjelasan,
    langkah: langkah,
    rincian: [
      'n = ${b.n} sesi',
      'Q1 ${_p(b.q1)} · Median ${_p(b.median)} · Q3 ${_p(b.q3)}',
      'IQR (lebar kotak) ${iqr.round()} poin',
      'Ekor bawah sampai ${_p(b.whiskerBawah)} · ekor atas sampai '
          '${_p(b.whiskerAtas)}',
      'Terendah ${_p(b.min)} · tertinggi ${_p(b.max)} · rata-rata '
          '${_p(rata)}',
      'Outlier: ${b.outlier.isEmpty ? 'tidak ada' : b.outlier.map(_p).join(', ')}',
      'Tren: $tren (${slope >= 0 ? '+' : ''}'
          '${slope.toStringAsFixed(1).replaceAll('.', ',')} poin/sesi)',
      'Sesi terakhir ${_p(b.terakhir)}',
      if (label.isNotEmpty) 'Pola pendamping: ${label.join(', ')}',
    ],
    cukup: true,
  );
}

// ============================ RADAR ============================

const _namaSegi = {
  3: 'Segitiga Seimbang',
  4: 'Segi Empat Seimbang',
  5: 'Pentagon Seimbang',
  6: 'Hexagon Seimbang',
  7: 'Heptagon Seimbang',
  8: 'Octagon Seimbang',
};

PolaHasil deteksiPolaRadar(List<double?> radar) {
  const judul = 'Radar 10 Dimensi';
  final terisi = <int>[
    for (var i = 0; i < radar.length; i++)
      if (radar[i] != null) i
  ];
  if (terisi.isEmpty) {
    return const PolaHasil(
      judul: judul,
      nama: 'Data Belum Cukup',
      polaDasar: 'Data Belum Cukup',
      labelPendamping: [],
      penjelasan: 'Belum ada dimensi radar yang terisi. Pola radar '
          'terbentuk setelah ada sesi tercatat.',
      langkah: 'Input sesi beberapa komponen dasar dulu.',
      rincian: ['Dimensi terisi: 0 dari 10'],
      cukup: false,
    );
  }
  final nilai = terisi.map((i) => radar[i]!).toList();
  final rata = _rata(nilai);
  final maks = nilai.reduce(math.max);
  final min = nilai.reduce(math.min);
  final iPuncak = terisi[nilai.indexOf(maks)];
  final iLembah = terisi[nilai.indexOf(min)];
  final kosong = 10 - terisi.length;
  final simpangan = math.sqrt(
      _rata(nilai.map((v) => (v - rata) * (v - rata)).toList()));

  // Puncak lokal melingkar (dimensi kosong dianggap 0 untuk bentuk).
  final bentuk = List.generate(10, (i) => radar[i] ?? 0);
  final puncakLokal = <int>[];
  for (var i = 0; i < 10; i++) {
    final kiri = bentuk[(i + 9) % 10];
    final kanan = bentuk[(i + 1) % 10];
    if (bentuk[i] > kiri + 12 && bentuk[i] > kanan + 12) {
      puncakLokal.add(i);
    }
  }
  // Pusat massa bentuk untuk miring/berat/lonjong.
  var cx = 0.0, cy = 0.0, totalBentuk = 0.0;
  var minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
  for (var i = 0; i < 10; i++) {
    final sudut = -math.pi / 2 + i * 2 * math.pi / 10;
    final x = bentuk[i] * math.cos(sudut);
    final y = bentuk[i] * math.sin(sudut);
    cx += x;
    cy += y;
    totalBentuk += bentuk[i];
    minX = math.min(minX, x);
    maxX = math.max(maxX, x);
    minY = math.min(minY, y);
    maxY = math.max(maxY, y);
  }
  if (totalBentuk > 0) {
    cx /= totalBentuk;
    cy /= totalBentuk;
  }
  final lebarX = maxX - minX;
  final tinggiY = maxY - minY;

  String dasar;
  if (maks <= 8) {
    dasar = 'Titik / Nyaris Nol';
  } else if (terisi.length == 1) {
    dasar = 'Satu Puncak';
  } else if (terisi.length == 2) {
    final jarak = (terisi[1] - terisi[0]).abs();
    dasar = (jarak >= 4 && jarak <= 6)
        ? 'Dua Puncak Berhadapan'
        : 'Dua Puncak Berdekatan';
  } else if (rata >= 90 && simpangan <= 15 && kosong <= 1) {
    dasar = 'Besar Penuh';
  } else if (rata <= 35 && simpangan <= 15 && kosong <= 2) {
    dasar = 'Kecil di Tengah';
  } else if (terisi.length >= 8 && simpangan <= 12 && rata >= 65) {
    dasar = 'Hampir Lingkaran';
  } else if (kosong == 1 && min >= 55 && maks - min >= 25) {
    dasar = 'Satu Lembah';
  } else if (puncakLokal.length >= 4 && simpangan >= 22) {
    dasar = 'Bintang Tajam / Spiky';
  } else if (puncakLokal.length == 3 && simpangan >= 15) {
    dasar = 'Tiga Puncak';
  } else if (puncakLokal.length >= 3 && simpangan >= 10) {
    dasar = 'Zigzag Halus';
  } else if (_namaSegi.containsKey(terisi.length) && simpangan <= 12) {
    dasar = _namaSegi[terisi.length]!;
  } else if (tinggiY > lebarX * 1.45 && terisi.length >= 5) {
    dasar = 'Lonjong Vertikal';
  } else if (lebarX > tinggiY * 1.45 && terisi.length >= 5) {
    dasar = 'Lonjong Horizontal';
  } else if (cy < -0.22) {
    dasar = 'Berat di Atas';
  } else if (cy > 0.22) {
    dasar = 'Berat di Bawah';
  } else if (cx > 0.22) {
    dasar = 'Miring Kanan';
  } else if (cx < -0.22) {
    dasar = 'Miring Kiri';
  } else if (terisi.length >= 6 && maks - min >= 35) {
    dasar = 'Cekung / Berlekuk';
  } else if (simpangan <= 12) {
    dasar = 'Hampir Lingkaran';
  } else {
    dasar = 'Cekung / Berlekuk';
  }

  final label = <String>[];
  void tambah(String s) {
    if (s != dasar && !label.contains(s)) label.add(s);
  }

  if (simpangan <= 12 && terisi.length >= 3) tambah('Seimbang');
  if (simpangan >= 25) tambah('Timpang');
  if (rata >= 90) tambah('Besar Penuh');
  if (rata <= 35 && maks > 8) tambah('Kecil di Tengah');
  if (cx > 0.22) tambah('Miring Kanan');
  if (cx < -0.22) tambah('Miring Kiri');
  if (cy < -0.22) tambah('Berat di Atas');
  if (cy > 0.22) tambah('Berat di Bawah');

  final luas = rata >= 85
      ? 'Luas Mendekati Target'
      : rata >= 55
          ? 'Luas Sedang'
          : 'Luas Kecil';
  final keseimbangan = simpangan <= 12
      ? 'Seimbang'
      : simpangan >= 25
          ? 'Timpang'
          : 'Cukup Seimbang';
  final bagianNama = <String>[dasar];
  if (terisi.length == 1) {
    bagianNama.add('${kDimensiRadar[iPuncak]} ${_p(maks)}');
    bagianNama.add('Sembilan Dimensi Kosong');
  } else {
    bagianNama.add('Puncak ${kDimensiRadar[iPuncak]} ${_p(maks)}');
    if (kosong > 0) {
      bagianNama.add('$kosong Dimensi Kosong');
    } else {
      bagianNama.add('Lembah ${kDimensiRadar[iLembah]} ${_p(min)}');
    }
    bagianNama.add(luas);
    if (keseimbangan != 'Cukup Seimbang') bagianNama.add(keseimbangan);
  }
  final nama = bagianNama.toSet().join(', ');

  final penjelasan = terisi.length == 1
      ? 'Radar berbentuk Satu Puncak: baru ${kDimensiRadar[iPuncak]} '
          '${_p(maks)} yang punya data dan menonjol sendirian. Sembilan '
          'dimensi lain belum terisi, jadi bentuknya belum bisa disebut '
          'seimbang atau miring; ini peta yang baru satu jalannya '
          'digambar.'
      : 'Radar berbentuk $dasar: ${terisi.length} dari 10 dimensi '
          'terisi, rata-rata ${_p(rata)} dari target. Puncaknya '
          '${kDimensiRadar[iPuncak]} ${_p(maks)}, '
          '${kosong > 0 ? 'masih ada $kosong dimensi kosong' : 'lembahnya ${kDimensiRadar[iLembah]} ${_p(min)}'}. '
          'Sebarannya ${keseimbangan.toLowerCase()} '
          '(simpangan ${simpangan.round()} poin).';
  final langkah = kosong > 0
      ? 'Isi dimensi kosong berikutnya dengan sesi komponen terkait, '
          'sambil menjaga puncak ${kDimensiRadar[iPuncak]}.'
      : 'Angkat lembah ${kDimensiRadar[iLembah]} (${_p(min)}) '
          '2–3x seminggu naik bertahap 5–10%; bentuk radar membesar '
          'paling cepat dari lembahnya.';

  return PolaHasil(
    judul: judul,
    nama: nama,
    polaDasar: dasar,
    labelPendamping: label,
    penjelasan: penjelasan,
    langkah: langkah,
    rincian: [
      'Dimensi terisi: ${terisi.length} dari 10',
      for (final i in terisi) '${kDimensiRadar[i]}: ${_p(radar[i]!)}',
      'Rata-rata ${_p(rata)} · simpangan ${simpangan.round()} poin',
      'Puncak ${kDimensiRadar[iPuncak]} ${_p(maks)}'
          '${kosong == 0 ? ' · lembah ${kDimensiRadar[iLembah]} ${_p(min)}' : ' · $kosong dimensi kosong'}',
      if (label.isNotEmpty) 'Pola pendamping: ${label.join(', ')}',
    ],
    cukup: true,
  );
}

/// Pola lengkap satu atlet: boxplot per komponen berdata + radar,
/// plus satu baris terpenting untuk widget homescreen.
PolaAtlet deteksiPolaAtlet(ProfilAtlet profil) {
  final box = <PolaHasil>[];
  for (var i = 0; i < 7; i++) {
    if (profil.box[i].n > 0) {
      box.add(deteksiPolaBox(
          profil.box[i], kKomponenBox[i], kKomponenBoxPanjang[i]));
    }
  }
  final radar = deteksiPolaRadar(profil.radar);
  // Terpenting: komponen cukup-data dengan sesi terbanyak; bila belum
  // ada, pola radar; bila radar pun kosong, ajakan input.
  String ringkas;
  final cukupBox = box.where((p) => p.cukup).toList();
  if (cukupBox.isNotEmpty) {
    var terbaik = cukupBox.first;
    var nTerbaik = -1;
    for (var i = 0; i < 7; i++) {
      if (profil.box[i].cukup && profil.box[i].n > nTerbaik) {
        nTerbaik = profil.box[i].n;
        terbaik = deteksiPolaBox(
            profil.box[i], kKomponenBox[i], kKomponenBoxPanjang[i]);
      }
    }
    ringkas = 'Pola ${terbaik.judul.split(' ').first}: ${terbaik.nama}';
  } else if (radar.cukup) {
    ringkas = 'Pola Radar: ${radar.nama}';
  } else {
    ringkas = 'Belum ada sesi · tap + untuk input';
  }
  return PolaAtlet(box: box, radar: radar, ringkasWidget: ringkas);
}
