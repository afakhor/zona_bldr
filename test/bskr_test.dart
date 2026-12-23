import 'package:athlete_dashboard/bskr.dart';
import 'package:athlete_dashboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  IsiBskr contoh() => IsiBskr(
        atlet: [
          Atlet(id: 'a1', nama: 'Coba', level: Level.senior),
          Atlet(id: 'a2', nama: 'Makasih', level: Level.junior),
        ],
        latihan: latihanBawaan(),
        sesi: [
          Sesi(
            id: 's1',
            atletId: 'a1',
            latihanId: 'push-up',
            namaLatihan: 'Push Up',
            daftarKlasifikasi: const [
              'MUSCULAR ENDURANCE',
              'STRENGTH',
              'CORE STABILITY'
            ],
            satuan: 'reps',
            arah: Arah.makinBesarBagus,
            agregasi: Agregasi.total,
            target: 75,
            level: Level.senior,
            tanggal: DateTime(2026, 12, 23),
            sets: const [20, 18, 15],
          ),
        ],
        temaId: 'blended-bright',
        atletTerpilihId: 'a2',
        latihanTerakhirId: 'push-up',
      );

  test('.bskr round-trip: tulis lalu baca hasilnya sama', () {
    final teks = tulisBskr(contoh(), sekarang: DateTime(2026, 12, 23, 11, 32));
    final isi = bacaBskr(teks);
    expect(isi.atlet.length, 2);
    expect(isi.atlet.first.nama, 'Coba');
    expect(isi.atlet.first.level, Level.senior);
    expect(isi.sesi.single.sets, [20, 18, 15]);
    expect(isi.sesi.single.daftarKlasifikasi.length, 3);
    expect(isi.latihan.any((l) => l.nama == 'Gerak Dasar'), isTrue);
    expect(isi.latihan.any((l) => l.nama == 'Gerak Jurus'), isTrue);
    expect(isi.atletTerpilihId, 'a2');
    expect(isi.dibuat, DateTime(2026, 12, 23, 11, 32));
  });

  test('nama file .bskr bertanggal jelas', () {
    expect(namaFileBskr(DateTime(2026, 12, 23, 11, 32)),
        'backup_zona_20261223_1132.bskr');
  });

  test('file salah ditolak dengan pesan jelas', () {
    expect(() => bacaBskr('ini bukan json'), throwsFormatException);
    expect(() => bacaBskr('{"version":2}'), throwsFormatException);
    expect(
        () => bacaBskr(
            '{"magic":"BSKR","app":"kalkulator","format":1,"data":{"version":2}}'),
        throwsFormatException);
    expect(
        () => bacaBskr(
            '{"magic":"BSKR","app":"zona_beladiri","format":99,"data":{"version":2}}'),
        throwsFormatException);
    expect(
        () => bacaBskr(
            '{"magic":"BSKR","app":"zona_beladiri","format":1,"data":{}}'),
        throwsFormatException);
  });
}
