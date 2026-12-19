// Tes satu isi tiga tempat: teks review/pola dari sumber yang sama.
import 'package:flutter_test/flutter_test.dart';
import 'package:athlete_dashboard/engine.dart';
import 'package:athlete_dashboard/isi_atlet.dart';

void main() {
  test('isi kosong jujur, urutan judul tetap', () {
    final profil = hitungProfil('a1', const []);
    final isi = buatIsiAtlet(profil: profil, sesiAtlet: const [], master: const []);
    expect(isi.teksReview, startsWith(kJudulReview));
    expect(isi.teksReview, contains('Latihan (Input):'));
    expect(isi.teksReview, contains('Cara Capai Target:'));
    expect(isi.teksPola, startsWith(kJudulPola));
    expect(isi.teksPolaBox, contains('Data Belum Cukup'));
    expect(kJudulBox, contains('Boxplot'));
    expect(kJudulRadar, contains('Radar 10 Dimensi'));
  });
}
