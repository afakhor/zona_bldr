// Indeks pencarian nama murid: awalan nama/kata didahulukan, lalu
// yang mengandung kata kunci. Tidak peka huruf besar/kecil.
import 'models.dart';

String _normal(String s) =>
    s.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

/// Saran auto-complete nama murid untuk kata kunci [query].
/// Urutan: awalan nama utuh, awalan salah satu kata, mengandung;
/// di dalam kelompok yang sama urut nama A-Z.
List<Atlet> saranMurid(List<Atlet> daftar, String query) {
  final q = _normal(query);
  final semua = [...daftar]
    ..sort((a, b) => _normal(a.nama).compareTo(_normal(b.nama)));
  if (q.isEmpty) return semua;
  int kelompok(Atlet a) {
    final nama = _normal(a.nama);
    if (nama.startsWith(q)) return 0;
    if (nama.split(' ').any((kata) => kata.startsWith(q))) return 1;
    if (nama.contains(q)) return 2;
    return 3;
  }

  return semua.where((a) => kelompok(a) < 3).toList()
    ..sort((a, b) {
      final k = kelompok(a).compareTo(kelompok(b));
      return k != 0 ? k : _normal(a.nama).compareTo(_normal(b.nama));
    });
}

