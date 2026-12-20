// Model data Zona Beladiri (rancangan baru 2026-12-17).
// Yang disimpan hanya: atlet, master latihan, dan sesi mentah.
// Grafik TIDAK disimpan; selalu dihitung ulang dari sesi (lihat engine.dart).

enum Level { junior, senior }

extension LevelX on Level {
  String get label => this == Level.junior ? 'Junior' : 'Senior';
  String get kode => this == Level.junior ? 'J' : 'S';
  static Level dariKode(String? k) =>
      (k == 'S' || k == 'Senior') ? Level.senior : Level.junior;
}

/// Arah skor latihan.
enum Arah { makinBesarBagus, makinKecilBagus }

/// Cara menggabungkan hasil antar-set menjadi satu nilai sesi.
enum Agregasi { total, terbaikBesar, terbaikKecil }

class Atlet {
  final String id;
  String nama;
  Level level; // level nempel di profil
  DateTime tanggalMulai;
  Atlet({required this.id, required this.nama, required this.level, DateTime? tanggalMulai})
      : tanggalMulai = tanggalMulai ?? DateTime.now();
  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'level': level.kode,
        'tanggalMulai': tanggalMulai.toIso8601String(),
      };
  factory Atlet.fromJson(Map<String, dynamic> j) => Atlet(
        id: j['id'].toString(),
        nama: (j['nama'] ?? '').toString(),
        level: LevelX.dariKode(j['level']?.toString()),
        tanggalMulai: DateTime.tryParse(j['tanggalMulai']?.toString() ?? ''),
      );
}

class Latihan {
  final String id;
  String nama;
  List<String> daftarKlasifikasi; // pertama = utama
  String satuan; // reps / detik / cm / putaran
  Arah arah;
  Agregasi agregasi;
  double targetJunior;
  double targetSenior;
  Latihan({
    required this.id,
    required this.nama,
    required this.daftarKlasifikasi,
    required this.satuan,
    required this.arah,
    required this.agregasi,
    required this.targetJunior,
    required this.targetSenior,
  });
  String get klasifikasi =>
      daftarKlasifikasi.isEmpty ? 'COORDINATION' : daftarKlasifikasi.first;
  double target(Level l) => l == Level.junior ? targetJunior : targetSenior;
  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'klasifikasi': klasifikasi,
        'daftarKlasifikasi': daftarKlasifikasi,
        'satuan': satuan,
        'arah': arah.name,
        'agregasi': agregasi.name,
        'targetJunior': targetJunior,
        'targetSenior': targetSenior,
      };
  factory Latihan.fromJson(Map<String, dynamic> j) => Latihan(
        id: j['id'].toString(),
        nama: (j['nama'] ?? '').toString(),
        daftarKlasifikasi: bacaDaftarKlasifikasi(j),
        satuan: (j['satuan'] ?? 'reps').toString(),
        arah: Arah.values.firstWhere((e) => e.name == j['arah'],
            orElse: () => Arah.makinBesarBagus),
        agregasi: Agregasi.values.firstWhere((e) => e.name == j['agregasi'],
            orElse: () => Agregasi.total),
        targetJunior: (j['targetJunior'] as num?)?.toDouble() ?? 1,
        targetSenior: (j['targetSenior'] as num?)?.toDouble() ?? 1,
      );
}

/// Satu sesi latihan mentah. Snapshot nama/klasifikasi/target/arah disimpan
/// agar edit master atau naik kelas tidak mengubah skor sesi lama.
class Sesi {
  final String id;
  final String atletId;
  final String latihanId;
  final String namaLatihan;
  final List<String> daftarKlasifikasi; // snapshot, pertama = utama
  final String satuan;
  final Arah arah;
  final Agregasi agregasi;
  final double target;
  final Level level; // level yang dipakai sesi ini
  DateTime tanggal;
  List<double> sets;
  String get klasifikasi =>
      daftarKlasifikasi.isEmpty ? 'COORDINATION' : daftarKlasifikasi.first;
  Sesi({
    required this.id,
    required this.atletId,
    required this.latihanId,
    required this.namaLatihan,
    required this.daftarKlasifikasi,
    required this.satuan,
    required this.arah,
    required this.agregasi,
    required this.target,
    required this.level,
    required this.tanggal,
    required this.sets,
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'atletId': atletId,
        'latihanId': latihanId,
        'namaLatihan': namaLatihan,
        'klasifikasi': klasifikasi,
        'daftarKlasifikasi': daftarKlasifikasi,
        'satuan': satuan,
        'arah': arah.name,
        'agregasi': agregasi.name,
        'target': target,
        'level': level.kode,
        'tanggal': tanggal.toIso8601String(),
        'sets': sets,
      };
  factory Sesi.fromJson(Map<String, dynamic> j) => Sesi(
        id: j['id'].toString(),
        atletId: j['atletId'].toString(),
        latihanId: (j['latihanId'] ?? '').toString(),
        namaLatihan: (j['namaLatihan'] ?? '').toString(),
        daftarKlasifikasi: bacaDaftarKlasifikasi(j),
        satuan: (j['satuan'] ?? 'reps').toString(),
        arah: Arah.values.firstWhere((e) => e.name == j['arah'],
            orElse: () => Arah.makinBesarBagus),
        agregasi: Agregasi.values.firstWhere((e) => e.name == j['agregasi'],
            orElse: () => Agregasi.total),
        target: (j['target'] as num?)?.toDouble() ?? 1,
        level: LevelX.dariKode(j['level']?.toString()),
        tanggal: DateTime.tryParse(j['tanggal']?.toString() ?? '') ?? DateTime.now(),
        sets: ((j['sets'] as List?) ?? [])
            .map((e) => (e as num).toDouble())
            .toList(),
      );
}

// ===== Pemetaan klasifikasi: SATU tabel untuk boxplot + radar =====
// Komponen boxplot (7) dan dimensi radar (10). Setiap klasifikasi input
// wajib punya pasangan di kedua grafik; tidak ada yang hilang di tengah.
const List<String> kKomponenBox = ['STR', 'END', 'SPD', 'CRD', 'FLX', 'BAL', 'REA'];
const List<String> kKomponenBoxPanjang = [
  'Strength', 'Endurance', 'Speed', 'Coordination', 'Flexibility', 'Balance', 'Reaction'
];
const List<String> kDimensiRadar = [
  'MUSC END', 'POWER', 'CORE', 'DYN FLEX', 'SPD END',
  'REACTIVE', 'AGILITY', 'ASA/IQ', 'MOBILITY', 'OPEN AGIL'
];

/// klasifikasi -> [indeks boxplot, indeks radar]
const Map<String, List<int>> kPetaKlasifikasi = {
  'STRENGTH': [0, 1],
  'POWER': [0, 1],
  'CORE STABILITY': [0, 2],
  'EXPLOSIVE STRENGTH': [0, 1],
  'STRENGTH ENDURANCE': [0, 0],
  'RATE OF FORCE DEVELOPMENT': [0, 1],
  'ISO-STRENGTH': [0, 2],
  'ECCENTRIC STRENGTH': [0, 1],
  'CORE ROTATIONAL POWER': [0, 2],
  'VERTICAL JUMP CAPACITY': [0, 1],
  'NEURAL DRIVE': [0, 1],
  'JOINT STABILITY': [0, 2],
  'PELVIC FLOOR CONTROL': [0, 2],
  'POSTURAL ALIGNMENT': [5, 2],
  'ENDURANCE': [1, 0],
  'MUSCULAR ENDURANCE': [1, 0],
  'ANAEROBIC CAPACITY': [1, 4],
  'AEROBIC EFFICIENCY': [1, 0],
  'RECOVERY RATE': [1, 0],
  'NEURAL FATIGUE LEVEL': [1, 0],
  'MENTAL TOUGHNESS': [1, 0],
  'SPEED': [2, 4],
  'SPEED ENDURANCE': [2, 4],
  'DECELERATION ABILITY': [2, 6],
  'CHANGE OF DIRECTION': [3, 6],
  'COORDINATION': [3, 7],
  'AGILITY': [3, 6],
  'OPEN AGILITY': [3, 9],
  'ANTICIPATION&SPATIAL AWARENESS': [3, 7],
  'ANTICIPATION': [3, 7],
  'SPATIAL AWARENESS': [3, 7],
  'LATERAL QUICKNESS': [3, 6],
  'FLEXIBILITY': [4, 3],
  'DYNAMIC FLEXIBILITY': [4, 3],
  'MOBILITY': [4, 8],
  'FLEXIBILITY-STRENGTH BALANCE': [4, 8],
  'FLEXIBILITY-NEURAL INTEGRATION': [4, 8],
  'BALANCE': [5, 8],
  'BALANCE RECOVERY': [5, 8],
  'REACTION TIME': [6, 5],
  'REACTIVE SPEED': [6, 5],
  'REACTIVE SPEED / QUICKNESS': [6, 5],
};

const List<String> kDaftarKlasifikasi = [
  'STRENGTH', 'ENDURANCE', 'SPEED', 'COORDINATION', 'FLEXIBILITY', 'BALANCE',
  'REACTION TIME', 'MUSCULAR ENDURANCE', 'POWER', 'CORE STABILITY',
  'DYNAMIC FLEXIBILITY', 'SPEED ENDURANCE', 'REACTIVE SPEED', 'AGILITY',
  'ANTICIPATION&SPATIAL AWARENESS', 'MOBILITY', 'OPEN AGILITY',
];

/// Normalisasi ejaan lama yang tidak konsisten (spasi di sekitar & dan /).
String normalKlasifikasi(String s) {
  var t = s.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  t = t.replaceAll('ANTICIPATION & SPATIAL AWARENESS',
      'ANTICIPATION&SPATIAL AWARENESS');
  t = t.replaceAll('REACTIVE SPEED/QUICKNESS', 'REACTIVE SPEED / QUICKNESS');
  if (t == 'REACTIVE SPEED / QUICKNESS') t = 'REACTIVE SPEED';
  return t;
}

List<int> petaKlasifikasi(String klasifikasi) =>
    kPetaKlasifikasi[normalKlasifikasi(klasifikasi)] ?? const [3, 7];

/// Baca daftar klasifikasi format baru; format lama klasifikasi tunggal
/// dibaca menjadi daftar isi 1. Kosong -> COORDINATION.
List<String> bacaDaftarKlasifikasi(Map<String, dynamic> j) {
  final mentah = j['daftarKlasifikasi'];
  final hasil = <String>[];
  if (mentah is List) {
    for (final e in mentah) {
      final k = normalKlasifikasi(e.toString());
      if (k.isNotEmpty && !hasil.contains(k)) hasil.add(k);
    }
  }
  if (hasil.isEmpty) {
    final tunggal = normalKlasifikasi((j['klasifikasi'] ?? '').toString());
    hasil.add(tunggal.isEmpty ? 'COORDINATION' : tunggal);
  }
  return hasil;
}

/// Poin boxplot unik yang kena daftar klasifikasi (tidak dobel).
Set<int> poinBoxDariDaftar(List<String> daftar) =>
    daftar.map((k) => petaKlasifikasi(k)[0]).toSet();

/// Poin radar unik yang kena daftar klasifikasi (tidak dobel).
Set<int> poinRadarDariDaftar(List<String> daftar) =>
    daftar.map((k) => petaKlasifikasi(k)[1]).toSet();

/// Master latihan awal. Target = total 3 set (reps/detik tahan) kecuali
/// latihan "terbaik" (sprint, lompat, reaksi) yang memakai hasil terbaik.
List<Latihan> latihanBawaan() => [
      Latihan(id: 'push-up', nama: 'Push Up', daftarKlasifikasi: ['MUSCULAR ENDURANCE', 'STRENGTH', 'CORE STABILITY'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 45, targetSenior: 75),
      Latihan(id: 'sit-up', nama: 'Sit Up', daftarKlasifikasi: ['MUSCULAR ENDURANCE'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 45, targetSenior: 75),
      Latihan(id: 'squat', nama: 'Squat', daftarKlasifikasi: ['STRENGTH'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 45, targetSenior: 75),
      Latihan(id: 'plank', nama: 'Plank', daftarKlasifikasi: ['CORE STABILITY'], satuan: 'detik', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 180, targetSenior: 270),
      Latihan(id: 'kuda-kuda', nama: 'Kuda-Kuda', daftarKlasifikasi: ['BALANCE'], satuan: 'detik', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 180, targetSenior: 270),
      Latihan(id: 'sprint-20m', nama: 'Sprint 20m', daftarKlasifikasi: ['SPEED ENDURANCE'], satuan: 'detik', arah: Arah.makinKecilBagus, agregasi: Agregasi.terbaikKecil, targetJunior: 3.8, targetSenior: 3.2),
      Latihan(id: 'shuttle-run', nama: 'Shuttle Run', daftarKlasifikasi: ['AGILITY'], satuan: 'detik', arah: Arah.makinKecilBagus, agregasi: Agregasi.terbaikKecil, targetJunior: 12, targetSenior: 10),
      Latihan(id: 'reaksi-tangkap', nama: 'Reaksi Tangkap', daftarKlasifikasi: ['REACTIVE SPEED'], satuan: 'detik', arah: Arah.makinKecilBagus, agregasi: Agregasi.terbaikKecil, targetJunior: 0.35, targetSenior: 0.28),
      Latihan(id: 'lompat-vertikal', nama: 'Lompat Vertikal', daftarKlasifikasi: ['POWER'], satuan: 'cm', arah: Arah.makinBesarBagus, agregasi: Agregasi.terbaikBesar, targetJunior: 35, targetSenior: 45),
      Latihan(id: 'sit-reach', nama: 'Sit and Reach', daftarKlasifikasi: ['DYNAMIC FLEXIBILITY'], satuan: 'cm', arah: Arah.makinBesarBagus, agregasi: Agregasi.terbaikBesar, targetJunior: 15, targetSenior: 22),
      Latihan(id: 'tendangan-beruntun', nama: 'Tendangan Beruntun', daftarKlasifikasi: ['SPEED ENDURANCE'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 30, targetSenior: 45),
      Latihan(id: 'pukulan-beruntun', nama: 'Pukulan Beruntun', daftarKlasifikasi: ['REACTIVE SPEED'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 45, targetSenior: 75),
      Latihan(id: 'keseimbangan-satu-kaki', nama: 'Keseimbangan Satu Kaki', daftarKlasifikasi: ['BALANCE'], satuan: 'detik', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 90, targetSenior: 150),
      Latihan(id: 'mobilitas-pinggul', nama: 'Mobilitas Pinggul', daftarKlasifikasi: ['MOBILITY'], satuan: 'cm', arah: Arah.makinBesarBagus, agregasi: Agregasi.terbaikBesar, targetJunior: 12, targetSenior: 18),
      Latihan(id: 'antisipasi-arah', nama: 'Antisipasi Arah', daftarKlasifikasi: ['ANTICIPATION&SPATIAL AWARENESS'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 24, targetSenior: 36),
      Latihan(id: 'open-agility-drill', nama: 'Open Agility Drill', daftarKlasifikasi: ['OPEN AGILITY'], satuan: 'detik', arah: Arah.makinKecilBagus, agregasi: Agregasi.terbaikKecil, targetJunior: 14, targetSenior: 11),
      Latihan(id: 'gerak-dasar', nama: 'Gerak Dasar', daftarKlasifikasi: ['COORDINATION', 'BALANCE', 'MOBILITY', 'FLEXIBILITY', 'ANTICIPATION&SPATIAL AWARENESS'], satuan: 'reps', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 30, targetSenior: 60),
      Latihan(id: 'gerak-jurus', nama: 'Gerak Jurus', daftarKlasifikasi: ['COORDINATION', 'BALANCE', 'MOBILITY', 'CORE STABILITY', 'ANTICIPATION&SPATIAL AWARENESS', 'AGILITY', 'OPEN AGILITY'], satuan: 'putaran', arah: Arah.makinBesarBagus, agregasi: Agregasi.total, targetJunior: 3, targetSenior: 6),
    ];

/// Lengkapi master lama: tambah Gerak Dasar/Jurus bila id belum ada, dan
/// Push Up bawaan lama persis (belum diedit user) jadi multi-klasifikasi.
/// Pilihan user yang sudah diubah tidak ditimpa. True bila ada perubahan.
bool lengkapiMasterBawaan(List<Latihan> master) {
  var berubah = false;
  final bawaan = latihanBawaan();
  for (final id in ['gerak-dasar', 'gerak-jurus']) {
    if (!master.any((l) => l.id == id)) {
      master.add(bawaan.firstWhere((l) => l.id == id));
      berubah = true;
    }
  }
  for (final l in master) {
    if (l.id == 'push-up' &&
        l.nama == 'Push Up' &&
        l.daftarKlasifikasi.length == 1 &&
        l.daftarKlasifikasi.first == 'MUSCULAR ENDURANCE' &&
        l.satuan == 'reps' &&
        l.arah == Arah.makinBesarBagus &&
        l.agregasi == Agregasi.total &&
        l.targetJunior == 45 &&
        l.targetSenior == 75) {
      l.daftarKlasifikasi = ['MUSCULAR ENDURANCE', 'STRENGTH', 'CORE STABILITY'];
      berubah = true;
    }
  }
  return berubah;
}
