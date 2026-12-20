import 'package:athlete_dashboard/engine.dart';
import 'package:athlete_dashboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

Sesi sesi(String atlet, String klas, List<double> sets,
        {Arah arah = Arah.makinBesarBagus,
        Agregasi agregasi = Agregasi.total,
        double target = 75,
        int hari = 1}) =>
    Sesi(
      id: '$atlet-$klas-$hari-${sets.join('-')}',
      atletId: atlet,
      latihanId: 'x',
      namaLatihan: 'Latihan',
      daftarKlasifikasi: [klas],
      satuan: 'reps',
      arah: arah,
      agregasi: agregasi,
      target: target,
      level: Level.senior,
      tanggal: DateTime(2026, 12, hari),
      sets: sets,
    );

void main() {
  test('skala tunggal: push up 20,18,15 target 75 = 71%', () {
    final s = skorPersen(
        sets: [20, 18, 15],
        agregasi: Agregasi.total,
        arah: Arah.makinBesarBagus,
        target: 75);
    expect(s.round(), 71);
  });

  test('plank makin lama makin tinggi, tidak dibalik', () {
    final sebentar = skorPersen(
        sets: [90, 90, 90],
        agregasi: Agregasi.total,
        arah: Arah.makinBesarBagus,
        target: 270);
    final lama = skorPersen(
        sets: [120, 120, 120],
        agregasi: Agregasi.total,
        arah: Arah.makinBesarBagus,
        target: 270);
    expect(sebentar, 100);
    expect(lama, greaterThan(sebentar));
    expect(lama, lessThanOrEqualTo(120));
  });

  test('sprint makin cepat makin tinggi', () {
    final lambat = skorPersen(
        sets: [4.0],
        agregasi: Agregasi.terbaikKecil,
        arah: Arah.makinKecilBagus,
        target: 3.2);
    final cepat = skorPersen(
        sets: [3.4, 3.2],
        agregasi: Agregasi.terbaikKecil,
        arah: Arah.makinKecilBagus,
        target: 3.2);
    expect(cepat, 100);
    expect(cepat, greaterThan(lambat));
  });

  test('median genap = rata-rata dua tengah, kuartil interpolasi', () {
    expect(median([10, 20, 30, 40]), 25);
    final t = [10.0, 20.0, 30.0, 40.0];
    expect(kuantil(t, 0.25), 17.5);
    expect(kuantil(t, 0.75), 32.5);
  });

  test('boxplot whisker 1,5 IQR dan outlier', () {
    final b = hitungBox([50, 55, 60, 62, 65, 68, 70, 118]);
    expect(b.cukup, isTrue);
    expect(b.outlier, contains(118));
    expect(b.whiskerAtas, lessThan(118));
    expect(b.terakhir, 118);
  });

  test('data <5 sesi belum cukup untuk box', () {
    expect(hitungBox([70, 80]).cukup, isFalse);
    expect(hitungBox([70, 80, 90, 100, 110]).cukup, isTrue);
  });

  test('semua klasifikasi input terpetakan ke box dan radar', () {
    for (final k in kDaftarKlasifikasi) {
      final p = petaKlasifikasi(k);
      expect(p[0], inInclusiveRange(0, 6), reason: k);
      expect(p[1], inInclusiveRange(0, 9), reason: k);
    }
    // Ejaan lama yang dulu hilang:
    expect(petaKlasifikasi('ANTICIPATION & SPATIAL AWARENESS'), [3, 7]);
    expect(petaKlasifikasi('REACTIVE SPEED / QUICKNESS'), [6, 5]);
    expect(petaKlasifikasi('AGILITY'), [3, 6]);
    expect(petaKlasifikasi('MOBILITY'), [4, 8]);
    expect(petaKlasifikasi('OPEN AGILITY'), [3, 9]);
    expect(petaKlasifikasi('STRENGTH'), [0, 1]);
  });

  test('radar berbobot: sesi terbaru paling berat, maks 5 sesi', () {
    final naik = radarBerbobot([40, 40, 40, 40, 100])!;
    final rataBiasa = (40 * 4 + 100) / 5;
    expect(naik, greaterThan(rataBiasa));
    expect(radarBerbobot([]), isNull);
    // Sesi lama di luar 5 terakhir tidak menyeret.
    expect(radarBerbobot([0, 100, 100, 100, 100, 100]), 100);
  });

  test('profil: tim lain tanpa diri sendiri, n ditampilkan', () {
    final semua = [
      sesi('a', 'MUSCULAR ENDURANCE', [75], hari: 1),
      sesi('b', 'MUSCULAR ENDURANCE', [37.5], hari: 1),
    ];
    final p = hitungProfil('a', semua);
    expect(p.radar[0], 100);
    expect(p.radarTimLain[0], 50);
    expect(p.nTimLain, 1);
    expect(p.box[1].rataTimLain, 50);
  });

  test('parse sets: per set dan desimal koma tunggal', () {
    expect(parseSets('20, 18, 15'), [20, 18, 15]);
    expect(parseSets('3,4'), [3.4]);
    expect(parseSets(''), isNull);
    expect(parseSets('abc'), isNull);
    expect(parseSets('0'), isNull);
  });

  test('review: data belum cukup dinyatakan jujur, tanpa perkiraan karangan', () {
    final sesiAtlet = [
      sesi('a', 'MUSCULAR ENDURANCE', [20, 18, 15], hari: 1),
      sesi('a', 'MUSCULAR ENDURANCE', [21, 19, 16], hari: 2),
    ];
    final profil = hitungProfil('a', sesiAtlet);
    final review = buatReview(
        profil: profil, sesiAtlet: sesiAtlet, master: latihanBawaan());
    expect(review.input, contains('Total 2 sesi'));
    expect(review.capaiTarget, contains('belum'));
    expect(review.capaiTarget, contains('5-10%'));
    expect(review.ringkasWidget, contains('Fokus'));
  });

  test('review: tren cukup memberi perkiraan sesi ke target', () {
    // Skor naik 40 -> 75 dalam 6 sesi dimensi MUSC END (target 75).
    final totals = [30.0, 37.5, 45.0, 52.5, 60.0, 56.25];
    final sesiAtlet = [
      for (var i = 0; i < totals.length; i++)
        sesi('a', 'MUSCULAR ENDURANCE', [totals[i]], hari: i + 1),
    ];
    final profil = hitungProfil('a', sesiAtlet);
    final review = buatReview(
        profil: profil, sesiAtlet: sesiAtlet, master: latihanBawaan());
    expect(review.capaiTarget, contains('diperkirakan'));
    expect(review.proses, contains('stabil'));
  });

  test('review: tanpa sesi tidak mengarang angka', () {
    final profil = hitungProfil('a', const []);
    final review = buatReview(
        profil: profil, sesiAtlet: const [], master: latihanBawaan());
    expect(review.input, contains('Belum ada sesi'));
    expect(review.ringkasWidget, contains('Belum ada sesi'));
  });
}
