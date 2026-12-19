// Tes mesin deteksi pola dinamis (lib/pola.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:athlete_dashboard/engine.dart';
import 'package:athlete_dashboard/pola.dart';

PolaHasil box(List<double> skor) =>
    deteksiPolaBox(hitungBox(skor), 'SPD', 'Speed');

void main() {
  group('katalog pola dasar', () {
    test('36 boxplot dan 24 radar', () {
      expect(katalogPolaBox.length, 36);
      expect(katalogPolaRadar.length, 24);
      expect(katalogPolaBox.toSet().length, 36);
      expect(katalogPolaRadar.toSet().length, 24);
    });
  });

  group('boxplot', () {
    test('data contoh Wingchun: SPD n=8 ekor atas 120', () {
      final p = box([55, 55, 60, 70, 78, 93, 93, 120]);
      expect(p.cukup, isTrue);
      expect(p.nama, contains('Miring Kanan'));
      expect(p.nama, contains('Ekor Atas Panjang'));
      expect(p.nama, contains('Di Bawah Target'));
      expect(p.penjelasan, contains('74%'));
    });

    test('data belum cukup jujur, tidak dikarang', () {
      final p = box([80, 90]);
      expect(p.cukup, isFalse);
      expect(p.nama, 'Data Belum Cukup');
    });

    test('sempit konsisten di atas target', () {
      final p = box([102, 104, 105, 106, 107, 108, 109, 110]);
      expect(p.labelPendamping, contains('Semua Di Atas Target'));
      expect(p.nama, contains('Konsisten'));
    });

    test('bimodal dua kubu', () {
      final p = box([40, 42, 45, 48, 85, 88, 90, 92]);
      expect(p.polaDasar, anyOf('Bimodal', 'Dua Kelompok Jauh'));
    });

    test('degenerate semua sama', () {
      final p = box([70, 70, 70, 70, 70, 70]);
      expect(p.polaDasar, 'Degenerate');
    });

    test('ceiling mentok atas', () {
      final p = box([108, 112, 115, 118, 119, 120, 120, 120]);
      expect(p.polaDasar, anyOf('Ceiling Effect', 'Tersensor Kanan'));
    });

    test('floor menumpuk di dasar', () {
      final p = box([5, 8, 10, 12, 15, 18, 20, 25]);
      expect(p.polaDasar, 'Floor Effect');
    });

    test('tren naik terbaca dari urutan waktu', () {
      final p = box([40, 48, 55, 62, 70, 78, 86, 94]);
      expect(p.nama, contains('Tren Naik'));
    });

    test('tren turun terbaca', () {
      final p = box([94, 86, 78, 70, 62, 55, 48, 40]);
      expect(p.nama, contains('Tren Turun'));
    });

    test('rakitan dinamis: nama berubah mengikuti data', () {
      final a = box([55, 55, 60, 70, 78, 93, 93, 120]);
      final b = box([102, 104, 105, 106, 107, 108, 109, 110]);
      expect(a.nama, isNot(b.nama));
      // Nama rakitan lebih kaya dari satu pola katalog.
      expect(a.nama.split(',').length, greaterThanOrEqualTo(3));
    });
  });

  group('radar', () {
    test('data contoh: satu puncak SPD END 86%', () {
      final radar = List<double?>.filled(10, null);
      radar[4] = 86; // SPD END
      final p = deteksiPolaRadar(radar);
      expect(p.polaDasar, 'Satu Puncak');
      expect(p.nama, contains('SPD END'));
      expect(p.nama, contains('Sembilan Dimensi Kosong'));
    });

    test('kosong = data belum cukup', () {
      final p = deteksiPolaRadar(List<double?>.filled(10, null));
      expect(p.cukup, isFalse);
    });

    test('hampir lingkaran penuh seimbang', () {
      final p = deteksiPolaRadar(
          [80, 82, 79, 81, 80, 83, 78, 80, 81, 79]);
      expect(p.polaDasar, 'Hampir Lingkaran');
      expect(p.nama, contains('Seimbang'));
    });

    test('besar penuh', () {
      final p = deteksiPolaRadar(
          [95, 98, 92, 96, 94, 97, 93, 95, 96, 94]);
      expect(p.polaDasar, 'Besar Penuh');
    });

    test('kecil di tengah', () {
      final p = deteksiPolaRadar(
          [25, 28, 22, 26, 24, 27, 23, 25, 26, 24]);
      expect(p.polaDasar, 'Kecil di Tengah');
    });

    test('pentagon seimbang lima dimensi', () {
      final radar = List<double?>.filled(10, null);
      for (var i = 0; i < 5; i++) {
        radar[i * 2] = 70;
      }
      final p = deteksiPolaRadar(radar);
      expect(p.polaDasar, 'Pentagon Seimbang');
    });

    test('dua puncak berhadapan', () {
      final radar = List<double?>.filled(10, null);
      radar[0] = 90;
      radar[5] = 85;
      final p = deteksiPolaRadar(radar);
      expect(p.polaDasar, 'Dua Puncak Berhadapan');
    });

    test('titik nyaris nol', () {
      final p = deteksiPolaRadar(
          [3, 5, 2, 4, 3, 5, 2, 4, 3, 2]);
      expect(p.polaDasar, 'Titik / Nyaris Nol');
    });
  });
}
