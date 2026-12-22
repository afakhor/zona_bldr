import 'package:athlete_dashboard/cari_murid.dart';
import 'package:athlete_dashboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final daftar = [
    Atlet(id: '1', nama: 'Rizky Pratama', level: Level.junior),
    Atlet(id: '2', nama: 'Rizki Ahmad', level: Level.senior),
    Atlet(id: '3', nama: 'Muhammad Rizky', level: Level.junior),
    Atlet(id: '4', nama: 'Budi Santoso', level: Level.senior),
    Atlet(id: '5', nama: 'Riza', level: Level.junior),
  ];

  test('awalan nama didahulukan, lalu awalan kata, tidak peka huruf', () {
    final hasil = saranMurid(daftar, 'RIZ').map((a) => a.nama).toList();
    expect(hasil, ['Riza', 'Rizki Ahmad', 'Rizky Pratama', 'Muhammad Rizky']);
  });

  test('mengandung kata kunci tetap ketemu', () {
    expect(saranMurid(daftar, 'sant').single.nama, 'Budi Santoso');
    expect(saranMurid(daftar, 'pratama').single.nama, 'Rizky Pratama');
  });

  test('kosong tampil semua urut A-Z, tidak ketemu tampil kosong', () {
    expect(saranMurid(daftar, '').length, 5);
    expect(saranMurid(daftar, '').first.nama, 'Budi Santoso');
    expect(saranMurid(daftar, 'xyz'), isEmpty);
  });
}
