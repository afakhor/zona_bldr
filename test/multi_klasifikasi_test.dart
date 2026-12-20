import 'package:athlete_dashboard/engine.dart';
import 'package:athlete_dashboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

Sesi sesiMulti(List<String> daftar, {String atlet = 'a', int hari = 1}) => Sesi(
      id: '$atlet-$hari-${daftar.join('-')}',
      atletId: atlet,
      latihanId: 'push-up',
      namaLatihan: 'Push Up',
      daftarKlasifikasi: daftar,
      satuan: 'reps',
      arah: Arah.makinBesarBagus,
      agregasi: Agregasi.total,
      target: 75,
      level: Level.senior,
      tanggal: DateTime(2026, 12, hari),
      sets: [75],
    );

void main() {
  test('satu sesi multi masuk semua poin, poin sama tidak dobel', () {
    final p = hitungProfil('a', [
      sesiMulti(['MUSCULAR ENDURANCE', 'STRENGTH', 'CORE STABILITY']),
    ]);
    // Box: END(1) dari MUSCULAR ENDURANCE, STR(0) dari STRENGTH+CORE (sekali).
    expect(p.box[1].n, 1);
    expect(p.box[0].n, 1);
    expect(p.sesiPerBox[0].length, 1);
    // Radar: MUSC END(0), POWER(1), CORE(2).
    expect(p.radar[0], 100);
    expect(p.radar[1], 100);
    expect(p.radar[2], 100);
    expect(p.radar[3], isNull);
  });

  test('format lama klasifikasi tunggal dibaca jadi daftar isi 1', () {
    final l = Latihan.fromJson({
      'id': 'x',
      'nama': 'Lama',
      'klasifikasi': 'BALANCE',
      'satuan': 'detik',
      'targetJunior': 90,
      'targetSenior': 150,
    });
    expect(l.daftarKlasifikasi, ['BALANCE']);
    expect(l.klasifikasi, 'BALANCE');
    final s = Sesi.fromJson({
      'id': 's1',
      'atletId': 'a',
      'namaLatihan': 'Lama',
      'klasifikasi': 'MOBILITY',
      'sets': [10],
      'tanggal': '2026-12-01T00:00:00.000',
    });
    expect(s.daftarKlasifikasi, ['MOBILITY']);
    // Format baru round-trip.
    final l2 = Latihan.fromJson(l.toJson());
    expect(l2.daftarKlasifikasi, ['BALANCE']);
  });

  test('master bawaan: Gerak Dasar, Gerak Jurus, Push Up multi', () {
    final bawaan = latihanBawaan();
    final dasar = bawaan.firstWhere((l) => l.id == 'gerak-dasar');
    expect(dasar.klasifikasi, 'COORDINATION');
    expect(dasar.daftarKlasifikasi, containsAll(['BALANCE', 'MOBILITY', 'FLEXIBILITY', 'ANTICIPATION&SPATIAL AWARENESS']));
    expect(dasar.targetJunior, 30);
    expect(dasar.targetSenior, 60);
    final jurus = bawaan.firstWhere((l) => l.id == 'gerak-jurus');
    expect(jurus.satuan, 'putaran');
    expect(jurus.daftarKlasifikasi, containsAll(['CORE STABILITY', 'AGILITY', 'OPEN AGILITY']));
    expect(jurus.targetJunior, 3);
    expect(jurus.targetSenior, 6);
    final push = bawaan.firstWhere((l) => l.id == 'push-up');
    expect(push.daftarKlasifikasi,
        ['MUSCULAR ENDURANCE', 'STRENGTH', 'CORE STABILITY']);
  });

  test('migrasi master lama: tambah gerak, push up lama jadi multi, edit user utuh', () {
    final master = <Latihan>[
      Latihan(
          id: 'push-up',
          nama: 'Push Up',
          daftarKlasifikasi: ['MUSCULAR ENDURANCE'],
          satuan: 'reps',
          arah: Arah.makinBesarBagus,
          agregasi: Agregasi.total,
          targetJunior: 45,
          targetSenior: 75),
      Latihan(
          id: 'custom',
          nama: 'Latihan Saya',
          daftarKlasifikasi: ['AGILITY'],
          satuan: 'reps',
          arah: Arah.makinBesarBagus,
          agregasi: Agregasi.total,
          targetJunior: 10,
          targetSenior: 20),
    ];
    expect(lengkapiMasterBawaan(master), isTrue);
    expect(master.any((l) => l.id == 'gerak-dasar'), isTrue);
    expect(master.any((l) => l.id == 'gerak-jurus'), isTrue);
    expect(master.firstWhere((l) => l.id == 'push-up').daftarKlasifikasi,
        ['MUSCULAR ENDURANCE', 'STRENGTH', 'CORE STABILITY']);
    expect(master.firstWhere((l) => l.id == 'custom').daftarKlasifikasi,
        ['AGILITY']);
    // Idempoten.
    expect(lengkapiMasterBawaan(master), isFalse);

    // Push Up yang sudah diedit user tidak ditimpa.
    final diedit = <Latihan>[
      Latihan(
          id: 'push-up',
          nama: 'Push Up',
          daftarKlasifikasi: ['STRENGTH'],
          satuan: 'reps',
          arah: Arah.makinBesarBagus,
          agregasi: Agregasi.total,
          targetJunior: 45,
          targetSenior: 75),
    ];
    lengkapiMasterBawaan(diedit);
    expect(diedit.first.daftarKlasifikasi, ['STRENGTH']);
  });
}
