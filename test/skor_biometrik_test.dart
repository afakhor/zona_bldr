import 'package:athlete_dashboard/engine.dart';
import 'package:athlete_dashboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

Sesi sesi(String atlet, List<String> klas, double skor, {int hari = 1}) =>
    Sesi(
      id: '$atlet-${klas.join('-')}-$hari-$skor',
      atletId: atlet,
      latihanId: 'x',
      namaLatihan: 'Latihan',
      daftarKlasifikasi: klas,
      satuan: 'reps',
      arah: Arah.makinBesarBagus,
      agregasi: Agregasi.total,
      target: 100,
      level: Level.senior,
      tanggal: DateTime(2026, 12, hari),
      sets: [skor],
    );

/// 5 sesi klasifikasi tunggal: box STR/END/SPD/CRD/FLX dan radar
/// POWER/MUSC END/SPD END/ASA-IQ/DYN FLEX terisi (syarat cukup).
List<Sesi> sesiCukup(String atlet, double skor) => [
      sesi(atlet, ['STRENGTH'], skor, hari: 1),
      sesi(atlet, ['MUSCULAR ENDURANCE'], skor, hari: 2),
      sesi(atlet, ['SPEED ENDURANCE'], skor, hari: 3),
      sesi(atlet, ['COORDINATION'], skor, hari: 4),
      sesi(atlet, ['FLEXIBILITY'], skor, hari: 5),
    ];

void main() {
  test('skor biometrik = (rata-rata median box + rata-rata radar) / 2', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['STRENGTH'], 80, hari: 1),
      sesi('a', ['MUSCULAR ENDURANCE'], 90, hari: 2),
      sesi('a', ['SPEED ENDURANCE'], 70, hari: 3),
      sesi('a', ['COORDINATION'], 60, hari: 4),
      sesi('a', ['FLEXIBILITY'], 100, hari: 5),
    ]);
    expect(d.cukup, isTrue);
    expect(d.komponenBoxTerisi, 5);
    expect(d.dimensiRadarTerisi, 5);
    expect(d.nilaiBox, 80);
    expect(d.nilaiRadar, 80);
    expect(d.skor, 80);
  });

  test('median boxplot tahan sesi luar biasa, komponen dibatasi 100', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['STRENGTH'], 60, hari: 1),
      sesi('a', ['STRENGTH'], 70, hari: 2),
      sesi('a', ['STRENGTH'], 120, hari: 3),
    ]);
    // Median berbobot sama = 70; nilai 120 dibatasi 100 sebelum agregasi.
    expect(d.medianBox[0], 70);
    final cap = hitungSkorBiometrik([sesi('a', ['STRENGTH'], 120)]);
    expect(cap.medianBox[0], 100);
    expect(cap.nilaiDimensiRadar[1], 100);
  });

  test('pendamping bobot 0,5, utama 1,0 pada median boxplot', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['STRENGTH'], 40, hari: 1),
      sesi('a', ['MUSCULAR ENDURANCE', 'STRENGTH'], 100, hari: 2),
    ]);
    // STR: 40 (bobot 1) dan 100 (bobot 0,5) -> median berbobot 40,
    // bukan rata-rata/median tak berbobot 70.
    expect(d.medianBox[0], 40);
    // END hanya dari utama MUSCULAR ENDURANCE.
    expect(d.medianBox[1], 100);
  });

  test('poin kena utama+pendamping sekaligus dihitung sekali bobot 1,0', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['STRENGTH', 'POWER'], 100, hari: 1),
      sesi('a', ['STRENGTH'], 40, hari: 2),
    ]);
    // Keduanya poin STR/POWER yang sama: bobot 1 dan 1 -> median 40.
    // Bila sesi pertama dobel (1 + 0,5), median akan jadi 100.
    expect(d.medianBox[0], 40);
  });

  test('radar: 5 sesi terakhir berbobot waktu dan klasifikasi', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['MUSCULAR ENDURANCE'], 0, hari: 1),
      sesi('a', ['MUSCULAR ENDURANCE'], 50, hari: 2),
      sesi('a', ['STRENGTH', 'MUSCULAR ENDURANCE'], 100, hari: 3),
    ]);
    // MUSC END: (0x1 + 50x2 + 100x(3x0,5)) / (1 + 2 + 1,5) = 250/4,5.
    expect(d.nilaiDimensiRadar[0], closeTo(250 / 4.5, 0.001));
  });

  test('data belum cukup: skor null, tanpa angka', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['STRENGTH'], 80, hari: 1),
      sesi('a', ['MUSCULAR ENDURANCE'], 80, hari: 2),
      sesi('a', ['SPEED ENDURANCE'], 80, hari: 3),
    ]);
    expect(d.cukup, isFalse);
    expect(d.skor, isNull);
    expect(d.komponenBoxTerisi, 3);
    expect(hitungSkorBiometrik(const []).skor, isNull);
  });

  test('utama dan pendamping dari latihan sesi terakhir', () {
    final d = hitungSkorBiometrik([
      sesi('a', ['STRENGTH'], 80, hari: 1),
      sesi(
          'a',
          [
            'COORDINATION',
            'BALANCE',
            'MOBILITY',
            'FLEXIBILITY',
            'ANTICIPATION&SPATIAL AWARENESS'
          ],
          90,
          hari: 2),
    ]);
    expect(d.utama, 'COORDINATION');
    expect(d.pendampingTeks,
        'BALANCE, MOBILITY, FLEXIBILITY, ANTICIPATION&SPATIAL AWARENESS');
    final tunggal = hitungSkorBiometrik([sesi('a', ['STRENGTH'], 80)]);
    expect(tunggal.pendampingTeks, '—');
  });

  test('peringkat: tertinggi 1, seri peringkat sama, belum cukup keluar',
      () {
    final atlet = [
      Atlet(id: 'a', nama: 'A', level: Level.junior),
      Atlet(id: 'b', nama: 'B', level: Level.senior),
      Atlet(id: 'c', nama: 'C', level: Level.junior),
      Atlet(id: 'd', nama: 'D', level: Level.junior),
    ];
    final semua = [
      ...sesiCukup('a', 80),
      ...sesiCukup('b', 80),
      ...sesiCukup('c', 60),
      sesi('d', ['STRENGTH'], 100),
    ];
    final p = hitungPeringkatBiometrik(atlet, semua);
    expect(p.length, 3);
    expect(p['a']!.peringkat, 1);
    expect(p['b']!.peringkat, 1);
    expect(p['c']!.peringkat, 3);
    expect(p['a']!.totalMurid, 3);
    expect(p.containsKey('d'), isFalse);
  });
}
