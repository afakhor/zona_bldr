// Halaman Input Sesi, Riwayat, Laporan Orang Tua, Pengaturan.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'backup_bskr.dart';
import 'charts.dart';
import 'engine.dart';
import 'isi_atlet.dart';
import 'laporan_pdf.dart';
import 'models.dart';
import 'pages.dart';
import 'store.dart';
import 'theme.dart';

/// Klasifikasi tampil rapi: "MUSCULAR ENDURANCE" -> "Muscular Endurance".
String labelKlasifikasi(String k) => k
    .split(' ')
    .map((w) => w.isEmpty
        ? w
        : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
    .join(' ');

/// Klasifikasi utama + pendamping ringkas.
String labelDaftarKlasifikasi(List<String> daftar) {
  if (daftar.isEmpty) return labelKlasifikasi('COORDINATION');
  final utama = labelKlasifikasi(daftar.first);
  if (daftar.length == 1) return utama;
  return '$utama +${daftar.length - 1} '
      '(${daftar.skip(1).map(labelKlasifikasi).join(', ')})';
}

/// Urutan opsi latihan: klasifikasi A-Z, di dalamnya nama latihan A-Z.
int bandingLatihan(Latihan a, Latihan b) {
  final k = a.klasifikasi.toLowerCase().compareTo(b.klasifikasi.toLowerCase());
  return k != 0 ? k : a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
}

class InputPage extends StatefulWidget {
  final AppStore store;
  final VoidCallback keSiswa;
  final VoidCallback keDashboard;
  const InputPage({super.key, required this.store, required this.keSiswa, required this.keDashboard});
  @override
  State<InputPage> createState() => InputPageState();
}

class InputPageState extends State<InputPage> {
  String? _atletId;
  Level? _level;
  String? _latihanId;
  DateTime _tanggal = DateTime.now();
  final _setsCtrl = TextEditingController();
  String? _pesanError;

  void siapkanUntuk(String atletId) {
    setState(() {
      _atletId = atletId;
      _level = null;
    });
  }

  @override
  void dispose() {
    _setsCtrl.dispose();
    super.dispose();
  }

  /// Pemilih latihan: daftar besar berkelompok klasifikasi A-Z, nama A-Z,
  /// garis tipis pembatas, item terpilih menonjol + centang, animasi
  /// muncul bertahap dan animasi tap sebelum sheet tertutup.
  Future<void> _bukaPilihLatihan(List<Latihan> urut, Level level) async {
    final aksen = Theme.of(context).colorScheme.primary;
    final dipilih = await showModalBottomSheet<Latihan>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        var terpilihId = _latihanId;
        return StatefulBuilder(
          builder: (context, setLocal) {
            final baris = <Widget>[];
            String? klasifikasiTerakhir;
            var indeks = 0;
            Widget animasiMasuk(Widget child) {
              final i = indeks++;
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 240 + (i > 12 ? 12 : i) * 25),
                curve: Curves.easeOut,
                builder: (_, v, c) => Opacity(
                  opacity: v,
                  child: Transform.translate(
                      offset: Offset(0, 14 * (1 - v)), child: c),
                ),
                child: child,
              );
            }

            for (final l in urut) {
              if (l.klasifikasi != klasifikasiTerakhir) {
                klasifikasiTerakhir = l.klasifikasi;
                if (baris.isNotEmpty) {
                  baris.add(const Divider(height: 1, thickness: 1));
                }
                baris.add(animasiMasuk(Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                  child: Text(
                    labelKlasifikasi(l.klasifikasi).toUpperCase(),
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        color: aksen),
                  ),
                )));
              }
              final terpilih = l.id == terpilihId;
              baris.add(animasiMasuk(Material(
                color: terpilih
                    ? aksen.withOpacity(0.13)
                    : Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    setLocal(() => terpilihId = l.id);
                    await Future<void>.delayed(
                        const Duration(milliseconds: 190));
                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext, l);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.nama,
                                  style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: terpilih
                                          ? FontWeight.w900
                                          : FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                '${labelDaftarKlasifikasi(l.daftarKlasifikasi)} · target '
                                '${level.label} ${fmtAngka(l.target(level))} '
                                '${l.satuan} · '
                                '${l.arah == Arah.makinBesarBagus ? 'makin besar makin bagus' : 'makin kecil makin bagus'}',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700),
                              ),
                            ]),
                      ),
                      AnimatedScale(
                        scale: terpilih ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutBack,
                        child: Icon(Icons.check_circle,
                            color: aksen, size: 26),
                      ),
                    ]),
                  ),
                ),
              )));
              baris.add(const Divider(height: 1, indent: 18, endIndent: 18));
            }
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(18, 2, 18, 0),
                        child: Text('Pilih Latihan',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w900)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
                        child: Text(
                            'Urut klasifikasi A-Z, nama A-Z · target '
                            'mengikuti level ${level.label}',
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey.shade700)),
                      ),
                      const Divider(height: 1, thickness: 1),
                      Expanded(child: ListView(children: baris)),
                    ]),
              ),
            );
          },
        );
      },
    );
    if (dipilih != null && mounted) {
      setState(() => _latihanId = dipilih.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    if (store.atlet.isEmpty) {
      return Kosong(
        judul: 'Daftarkan murid dulu',
        pesan: 'Input sesi membutuhkan murid terdaftar beserta level Junior/Senior-nya.',
        tombol: 'Daftar Murid',
        onTombol: widget.keSiswa,
      );
    }
    _atletId ??= store.atletTerpilih?.id;
    if (!store.atlet.any((a) => a.id == _atletId)) _atletId = store.atlet.first.id;
    final atlet = store.atlet.firstWhere((a) => a.id == _atletId);
    _level ??= atlet.level;
    final latihanUrut = [...store.latihan]..sort(bandingLatihan);
    _latihanId ??= latihanUrut.any((l) => l.id == store.latihanTerakhirId)
        ? store.latihanTerakhirId
        : latihanUrut.first.id;
    if (!latihanUrut.any((l) => l.id == _latihanId)) _latihanId = latihanUrut.first.id;
    final latihan = latihanUrut.firstWhere((l) => l.id == _latihanId);
    final sets = parseSets(_setsCtrl.text);
    final skor = sets == null
        ? null
        : skorPersen(sets: sets, agregasi: latihan.agregasi, arah: latihan.arah, target: latihan.target(_level!));
    final turun = (sets != null && latihan.agregasi == Agregasi.total)
        ? penurunanSet(sets)
        : null;

    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      const Text('Input Sesi Latihan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _atletId,
        decoration: const InputDecoration(labelText: 'Murid'),
        items: store.atlet
            .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.nama} · profil ${a.level.label}', style: const TextStyle(fontSize: 16))))
            .toList(),
        onChanged: (v) => setState(() {
          _atletId = v;
          _level = store.atlet.firstWhere((a) => a.id == v).level;
        }),
      ),
      const SizedBox(height: 12),
      const Text('Level sesi ini', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      const SizedBox(height: 6),
      SegmentedButton<Level>(
        segments: const [
          ButtonSegment(value: Level.junior, label: Text('Junior', style: TextStyle(fontSize: 16))),
          ButtonSegment(value: Level.senior, label: Text('Senior', style: TextStyle(fontSize: 16))),
        ],
        selected: {_level!},
        onSelectionChanged: (s) => setState(() => _level = s.first),
      ),
      Text('Mengikuti profil ${atlet.nama} (${atlet.level.label}); bisa diganti untuk sesi ini saja.',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
      const SizedBox(height: 12),
      const Text('Latihan (master)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      const SizedBox(height: 6),
      Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _bukaPilihLatihan(latihanUrut, _level!),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade500),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(
                              begin: const Offset(0, 0.18),
                              end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey('${latihan.id}-${_level!.label}'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(latihan.nama,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        '${labelDaftarKlasifikasi(latihan.daftarKlasifikasi)} · target '
                        '${_level!.label} ${fmtAngka(latihan.target(_level!))} '
                        '${latihan.satuan} · '
                        '${latihan.arah == Arah.makinBesarBagus ? 'makin besar makin bagus' : 'makin kecil makin bagus'}',
                        style: TextStyle(
                            fontSize: 13.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down_circle_outlined, size: 26),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.calendar_month),
            label: Text(fmtTanggal(_tanggal), style: const TextStyle(fontSize: 16)),
            onPressed: () async {
              final t = await showDatePicker(
                context: context,
                initialDate: _tanggal,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (t != null) setState(() => _tanggal = t);
            },
          ),
        ),
      ]),
      const SizedBox(height: 12),
      TextField(
        controller: _setsCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          labelText: 'Hasil per set (${latihan.satuan})',
          hintText: latihan.agregasi == Agregasi.total ? 'cth: 20, 18, 15' : 'cth: 3,4',
          errorText: _pesanError,
        ),
        onChanged: (_) => setState(() => _pesanError = null),
      ),
      const SizedBox(height: 12),
      Card(
        color: WarnaGrafik.atlet.withOpacity(0.10),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            const Text('Pratinjau skor sesi ini', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween(begin: 0.82, end: 1.0).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                  skor == null ? '—' : '${skor.round()}%',
                  key: ValueKey(
                      '${latihan.id}-${_level!.label}-${skor?.round()}'),
                  style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: WarnaGrafik.atlet)),
            ),
            if (sets != null)
              Text(
                latihan.agregasi == Agregasi.total
                    ? 'Total ${fmtAngka(nilaiSesi(sets, latihan.agregasi))} ${latihan.satuan} dari target ${_level!.label} ${fmtAngka(latihan.target(_level!))} ${latihan.satuan}'
                        '${turun != null ? ' · set terakhir turun ${turun.round()}% dari set pertama' : ''}'
                    : '${latihan.agregasi == Agregasi.terbaikKecil ? 'Tercepat' : 'Terbaik'} ${fmtAngka(nilaiSesi(sets, latihan.agregasi))} ${latihan.satuan}, target ${_level!.label} ${fmtAngka(latihan.target(_level!))} ${latihan.satuan}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      FilledButton.icon(
        icon: const Icon(Icons.save),
        label: const Text('SIMPAN SESI'),
        onPressed: () {
          if (sets == null) {
            setState(() => _pesanError =
                'Isi hasil per set dulu, cth: 20, 18, 15. Angka harus lebih dari 0.');
            return;
          }
          store.tambahSesi(Sesi(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            atletId: atlet.id,
            latihanId: latihan.id,
            namaLatihan: latihan.nama,
            daftarKlasifikasi: [...latihan.daftarKlasifikasi],
            satuan: latihan.satuan,
            arah: latihan.arah,
            agregasi: latihan.agregasi,
            target: latihan.target(_level!),
            level: _level!,
            tanggal: _tanggal,
            sets: sets,
          ));
          _setsCtrl.clear();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Sesi ${latihan.nama} ${atlet.nama} tersimpan. Grafik & widget sudah sinkron.'),
            action: SnackBarAction(label: 'Lihat Grafik', onPressed: widget.keDashboard),
          ));
          setState(() {});
        },
      ),
    ]);
  }
}

class RiwayatPage extends StatelessWidget {
  final AppStore store;
  const RiwayatPage({super.key, required this.store});
  @override
  Widget build(BuildContext context) {
    final atlet = store.atletTerpilih;
    if (atlet == null) {
      return const Kosong(judul: 'Belum ada murid', pesan: 'Riwayat sesi akan muncul setelah murid didaftarkan dan dilatih.');
    }
    final daftar = store.sesiAtlet(atlet.id);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      DropdownButtonFormField<String>(
        value: atlet.id,
        decoration: const InputDecoration(labelText: 'Murid'),
        items: store.atlet
            .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.nama} · ${a.level.label}', style: const TextStyle(fontSize: 16))))
            .toList(),
        onChanged: (v) { if (v != null) store.pilihAtlet(v); },
      ),
      const SizedBox(height: 12),
      if (daftar.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 32),
          child: Kosong(judul: 'Belum ada sesi', pesan: 'Input sesi pertama dari tab Input. Riwayat mentah inilah asal semua grafik.'),
        ),
      for (final s in daftar)
        Card(
          child: ListTile(
            title: Text('${s.namaLatihan} · ${skorSesi(s).round()}%',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            subtitle: Text('${fmtTanggal(s.tanggal)} · ${s.level.label}\n${rumusSesi(s)}',
                style: const TextStyle(fontSize: 14)),
            isThreeLine: true,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.edit), tooltip: 'Edit sesi', onPressed: () => _editSesi(context, s)),
              IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'Hapus sesi', onPressed: () => _hapusSesi(context, s)),
            ]),
          ),
        ),
    ]);
  }

  Future<void> _editSesi(BuildContext context, Sesi s) async {
    final ctrl = TextEditingController(text: s.sets.map(fmtAngka).join(', '));
    var tanggal = s.tanggal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Edit ${s.namaLatihan}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: ctrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Hasil per set (${s.satuan})')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month),
              label: Text(fmtTanggal(tanggal)),
              onPressed: () async {
                final t = await showDatePicker(context: context, initialDate: tanggal,
                    firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)));
                if (t != null) setLocal(() => tanggal = t);
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final sets = parseSets(ctrl.text);
    if (sets == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Format hasil per set tidak valid, perubahan dibatalkan.')));
      }
      return;
    }
    s.sets = sets;
    s.tanggal = tanggal;
    store.ubahSesi(s);
  }

  Future<void> _hapusSesi(BuildContext context, Sesi s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus sesi ini?'),
        content: Text('${s.namaLatihan} ${fmtTanggal(s.tanggal)} · ${skorSesi(s).round()}%\nGrafik akan langsung terkoreksi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    store.hapusSesi(s.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Sesi dihapus, grafik terkoreksi.'),
        action: SnackBarAction(label: 'Urungkan', onPressed: () => store.kembalikanSesi(s)),
      ));
    }
  }
}

class LaporanPage extends StatefulWidget {
  final AppStore store;
  const LaporanPage({super.key, required this.store});
  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  bool _mengirim = false;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final atlet = store.atletTerpilih;
    if (atlet == null) {
      return Scaffold(appBar: AppBar(title: const Text('Laporan Orang Tua')),
          body: const Kosong(judul: 'Belum ada murid', pesan: 'Daftarkan murid dulu untuk membuat laporan.'));
    }
    final profil = hitungProfil(atlet.id, store.sesi);
    final isi = buatIsiAtlet(
        profil: profil,
        sesiAtlet: store.sesiAtlet(atlet.id),
        master: store.latihan);
    final daftar = store.sesiAtlet(atlet.id).take(12).toList();
    final tema = temaDariId(store.temaId);
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Orang Tua')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
            color: tema.latar,
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Image.asset('assets/images/logo.png', width: 52, height: 52,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.sports_martial_arts, size: 44)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Laporan Performa ${atlet.nama}',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900)),
                ),
              ]),
              Text('${atlet.level.label} · ${fmtTanggal(DateTime.now())} · total ${profil.totalSesi} sesi',
                  style: const TextStyle(fontSize: 14)),
              // Urutan sama persis dashboard/PDF/widget.
              const SizedBox(height: 12),
              const Text(kJudulReview,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Builder(builder: (context) {
                final review = isi.review;
                Widget bagian(String judul, String isiTeks) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('$judul: $isiTeks',
                          style: const TextStyle(fontSize: 13.5)),
                    );
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bagian('Latihan (Input)', review.input),
                      bagian('Proses', review.proses),
                      bagian('Progres (Output)', review.progres),
                      bagian('Cara Capai Target', review.capaiTarget),
                    ]);
              }),
              const SizedBox(height: 12),
              const Text(kJudulBox, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const Text(kSubBox, style: TextStyle(fontSize: 12.5)),
              BoxplotChart(box: profil.box),
              const LegendaGrafik(),
              const Text(kCatatanBox, style: TextStyle(fontSize: 12.5)),
              const SizedBox(height: 12),
              const Text(kJudulRadar, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(kSubRadar(profil.nTimLain), style: const TextStyle(fontSize: 12.5)),
              RadarChart(atlet: profil.radar, timLain: profil.radarTimLain),
              const LegendaGrafik(),
              if (profil.radar.any((v) => v == null))
                const Text(kCatatanRadar, style: TextStyle(fontSize: 12.5)),
              const SizedBox(height: 12),
              const Text(kJudulPola,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              for (final pola in [...isi.pola.box, isi.pola.radar]) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('${pola.judul}: ${pola.nama}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                ),
                Text('${pola.penjelasan} ${pola.langkah}',
                    style: const TextStyle(fontSize: 13.5)),
                if (pola.labelPendamping.isNotEmpty)
                  Text('Pola pendamping: ${pola.labelPendamping.join(', ')}.',
                      style: const TextStyle(fontSize: 12.5)),
              ],
              const SizedBox(height: 12),
              const Text('Sesi Terakhir & Rumus Skor', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const Text('Skor = hasil dibanding target level, skala 0-120% (100 = target).',
                  style: TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              if (daftar.isEmpty) const Text('Belum ada sesi tercatat.'),
              for (final s in daftar)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('${fmtTanggal(s.tanggal)} · ${s.namaLatihan} · ${s.level.label}\n${rumusSesi(s)}',
                      style: const TextStyle(fontSize: 13.5)),
                ),
              const SizedBox(height: 14),
              const Text('dibuat oleh Heru Wingchun.Hapki!!!',
                  style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, fontWeight: FontWeight.w700)),
            ]),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.picture_as_pdf),
          label: Text(_mengirim ? 'Menyiapkan PDF…' : 'Kirim Laporan (PDF)'),
          onPressed: _mengirim ? null : () => _kirim(atlet),
        ),
        const SizedBox(height: 8),
        const Text('Laporan dikirim sebagai file PDF A4 (tidak pecah seperti gambar): grafik, review, tabel sesi mentah, target, dan rumus — orang tua bisa memeriksa asal setiap angka. Halaman terakhir PDF berisi lambang BABE CLUB dan gambar Heru Wingchun berdampingan.',
            style: TextStyle(fontSize: 13.5)),
      ]),
    );
  }

  Future<void> _kirim(Atlet atlet) async {
    setState(() => _mengirim = true);
    try {
      final file = await buatPdfLaporan(
          context: context, store: widget.store, atlet: atlet);
      await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/pdf')],
          text: 'Laporan performa ${atlet.nama} — Zona Beladiri (PDF)');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal menyiapkan PDF laporan. Coba lagi.')));
      }
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }
}

class PengaturanPage extends StatelessWidget {
  final AppStore store;
  const PengaturanPage({super.key, required this.store});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Tema Terang (selalu light mode)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in kTemaTerang)
            ChoiceChip(
              label: Text(t.nama),
              avatar: CircleAvatar(backgroundColor: t.aksen, radius: 9),
              selected: store.temaId == t.id,
              onSelected: (_) => store.gantiTema(t.id),
            ),
        ]),
        const SizedBox(height: 22),
        Row(children: [
          const Expanded(child: Text('Master Latihan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          FilledButton.icon(onPressed: () => _formLatihan(context), icon: const Icon(Icons.add), label: const Text('Tambah')),
        ]),
        const SizedBox(height: 8),
        for (final l in ([...store.latihan]..sort(bandingLatihan)))
          Card(
            child: ListTile(
              title: Text(l.nama, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              subtitle: Text('${l.daftarKlasifikasi.join(', ')} · ${l.satuan} · ${l.arah == Arah.makinBesarBagus ? 'makin besar bagus' : 'makin kecil bagus'}\nTarget J ${fmtAngka(l.targetJunior)} · S ${fmtAngka(l.targetSenior)}',
                  style: const TextStyle(fontSize: 13.5)),
              isThreeLine: true,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.edit), onPressed: () => _formLatihan(context, latihan: l)),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => store.hapusLatihan(l.id)),
              ]),
            ),
          ),
        const SizedBox(height: 22),
        const Text('Backup & Restore', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.backup),
            label: const Text('Backup .bskr'),
            onPressed: () => backupBskr(context, store),
          )),
          const SizedBox(width: 10),
          Expanded(child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload .bskr'),
            onPressed: () => uploadBskr(context, store),
          )),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.copy),
            label: const Text('Salin Backup'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: store.eksporBackup()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Kode backup tersalin. Simpan di catatan/WA pelatih.')));
              }
            },
          )),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.restore),
            label: const Text('Restore'),
            onPressed: () => _restore(context),
          )),
        ]),
        const SizedBox(height: 26),
        const Center(child: Text('Zona Beladiri\nPapan Performa Member\n\ndibuat oleh Heru Wingchun.Hapki!!!',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 14))),
      ]),
    );
  }

  Future<void> _restore(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore Data'),
        content: TextField(controller: ctrl, maxLines: 5,
            decoration: const InputDecoration(labelText: 'Tempel kode backup di sini')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restore')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final berhasil = store.imporBackup(ctrl.text);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(berhasil
            ? 'Restore berhasil. Grafik dihitung ulang dari sesi mentah.'
            : 'Format kode backup salah atau rusak.')));
  }

  Future<void> _formLatihan(BuildContext context, {Latihan? latihan}) async {
    final namaCtrl = TextEditingController(text: latihan?.nama ?? '');
    final targetJCtrl = TextEditingController(text: latihan == null ? '' : fmtAngka(latihan.targetJunior));
    final targetSCtrl = TextEditingController(text: latihan == null ? '' : fmtAngka(latihan.targetSenior));
    var daftarKlasifikasi = latihan == null
        ? <String>[kDaftarKlasifikasi.first]
        : [...latihan.daftarKlasifikasi];
    var satuan = latihan?.satuan ?? 'reps';
    var arah = latihan?.arah ?? Arah.makinBesarBagus;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(latihan == null ? 'Tambah Latihan' : 'Edit Latihan'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama latihan')),
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Klasifikasi biomotorik (pilih 1 atau lebih, pertama = utama)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final k in ([...kDaftarKlasifikasi]..sort()))
                    FilterChip(
                      label: Text(labelKlasifikasi(k),
                          style: const TextStyle(fontSize: 12.5)),
                      selected: daftarKlasifikasi.contains(k),
                      showCheckmark: true,
                      onSelected: (pilih) => setLocal(() {
                        if (pilih) {
                          if (!daftarKlasifikasi.contains(k)) {
                            daftarKlasifikasi.add(k);
                          }
                        } else if (daftarKlasifikasi.length > 1) {
                          daftarKlasifikasi.remove(k);
                        }
                      }),
                    ),
                ],
              ),
              const Divider(height: 18, thickness: 1),
              Align(
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    'Masuk poin boxplot: '
                    '${(poinBoxDariDaftar(daftarKlasifikasi).toList()..sort()).map((i) => kKomponenBox[i]).join(', ')}'
                    ' · radar: '
                    '${(poinRadarDariDaftar(daftarKlasifikasi).toList()..sort()).map((i) => kDimensiRadar[i]).join(', ')}',
                    key: ValueKey(daftarKlasifikasi.join('|')),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: satuan,
                decoration: const InputDecoration(labelText: 'Satuan'),
                items: const [
                  DropdownMenuItem(value: 'reps', child: Text('reps')),
                  DropdownMenuItem(value: 'detik', child: Text('detik')),
                  DropdownMenuItem(value: 'cm', child: Text('cm')),
                  DropdownMenuItem(value: 'putaran', child: Text('putaran')),
                ],
                onChanged: (v) => setLocal(() => satuan = v!),
              ),
              const SizedBox(height: 10),
              SegmentedButton<Arah>(
                segments: const [
                  ButtonSegment(value: Arah.makinBesarBagus, label: Text('Makin besar bagus')),
                  ButtonSegment(value: Arah.makinKecilBagus, label: Text('Makin kecil bagus')),
                ],
                selected: {arah},
                onSelectionChanged: (s) => setLocal(() => arah = s.first),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: targetJCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target Junior'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: targetSCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target Senior'))),
              ]),
              const SizedBox(height: 6),
              const Text('Target reps/detik tahan = total 3 set. Sprint/lompat/reaksi = hasil terbaik.',
                  style: TextStyle(fontSize: 12.5)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final tj = double.tryParse(targetJCtrl.text.replaceAll(',', '.')) ?? 0;
    final ts = double.tryParse(targetSCtrl.text.replaceAll(',', '.')) ?? 0;
    if (namaCtrl.text.trim().isEmpty || tj <= 0 || ts <= 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Nama dan target Junior/Senior wajib diisi angka > 0.')));
      }
      return;
    }
    final agregasi = arah == Arah.makinKecilBagus
        ? Agregasi.terbaikKecil
        : (satuan == 'cm' ? Agregasi.terbaikBesar : Agregasi.total);
    store.simpanLatihan(Latihan(
      id: latihan?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      nama: namaCtrl.text.trim(),
      daftarKlasifikasi: daftarKlasifikasi,
      satuan: satuan,
      arah: arah,
      agregasi: agregasi,
      targetJunior: tj,
      targetSenior: ts,
    ));
  }
}
