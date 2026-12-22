// Halaman Dashboard & Siswa.
import 'package:flutter/material.dart';
import 'charts.dart';
import 'engine.dart';
import 'isi_atlet.dart';
import 'models.dart';
import 'pola.dart';
import 'store.dart';
import 'theme.dart';

String fmtTanggal(DateTime t) {
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${t.day} ${bulan[t.month - 1]} ${t.year}';
}

class Kosong extends StatelessWidget {
  final String judul;
  final String pesan;
  final String? tombol;
  final VoidCallback? onTombol;
  const Kosong({super.key, required this.judul, required this.pesan, this.tombol, this.onTombol});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.sports_martial_arts, size: 64, color: WarnaGrafik.atlet),
            const SizedBox(height: 14),
            Text(judul, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(pesan, style: const TextStyle(fontSize: 15), textAlign: TextAlign.center),
            if (tombol != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onTombol, child: Text(tombol!)),
            ],
          ]),
        ),
      );
}

class DashboardPage extends StatelessWidget {
  final AppStore store;
  final VoidCallback keInput;
  final VoidCallback keSiswa;
  final VoidCallback keLaporan;
  const DashboardPage({super.key, required this.store, required this.keInput, required this.keSiswa, required this.keLaporan});

  @override
  Widget build(BuildContext context) {
    final atlet = store.atletTerpilih;
    if (atlet == null) {
      return Kosong(
        judul: 'Belum ada murid',
        pesan: 'Daftarkan murid pertama, lalu input sesi latihannya. Grafik akan lahir dari data itu, bukan karangan.',
        tombol: 'Daftar Murid',
        onTombol: keSiswa,
      );
    }
    final profil = hitungProfil(atlet.id, store.sesi);
    // Satu isi untuk dashboard = PDF = widget (lib/isi_atlet.dart).
    final isi = buatIsiAtlet(
        profil: profil,
        sesiAtlet: store.sesiAtlet(atlet.id),
        master: store.latihan);
    final terakhir = profil.sesiTerakhir;
    final peringkat = hitungPeringkatBiometrik(store.atlet, store.sesi)[atlet.id];
    final skorBio = peringkat?.detail ?? hitungSkorBiometrik(store.sesiAtlet(atlet.id));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            value: atlet.id,
            decoration: const InputDecoration(labelText: 'Murid'),
            items: store.atlet
                .map((a) => DropdownMenuItem(value: a.id, child: Text('${a.nama} · ${a.level.label}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))))
                .toList(),
            onChanged: (v) { if (v != null) store.pilihAtlet(v); },
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(onPressed: keLaporan, icon: const Icon(Icons.share), label: const Text('Laporan')),
      ]),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: terakhir == null
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${atlet.nama} belum punya sesi', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    const Text('Input sesi pertama agar boxplot dan radar mulai terbentuk dari data nyata.', style: TextStyle(fontSize: 15)),
                    const SizedBox(height: 12),
                    FilledButton.icon(onPressed: keInput, icon: const Icon(Icons.add), label: const Text('Input Sesi Pertama')),
                  ])
              : Wrap(spacing: 18, runSpacing: 10, children: [
                    _ringkas('Sesi terakhir', '${terakhir.namaLatihan}\n${skorSesi(terakhir).round()}% · ${fmtTanggal(terakhir.tanggal)}'),
                    _ringkas('Total sesi', '${profil.totalSesi}'),
                    _ringkas('Tren', profil.tren == null ? 'data belum cukup' : '${profil.tren! >= 0 ? 'Naik' : 'Turun'} ${profil.tren!.abs().round()} poin'),
                    if (profil.dimensiTerkuat != null)
                      _ringkas('Terkuat', kDimensiRadar[profil.dimensiTerkuat!]),
                    if (profil.dimensiTerlemah != null)
                      _ringkas('Terlemah', kDimensiRadar[profil.dimensiTerlemah!]),
                  ]),
        ),
      ),

      const SizedBox(height: 12),
      Card(
        child: InkWell(
          onTap: () => _detailSkorBiometrik(context, skorBio, peringkat),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(
                      child: Text('Skor Biometrik',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    Text(
                        skorBio.cukup
                            ? '${skorBio.skor!.round()}'
                            : 'Data Belum Cukup',
                        style: TextStyle(
                            fontSize: skorBio.cukup ? 34 : 17,
                            fontWeight: FontWeight.w900,
                            color: WarnaGrafik.atlet)),
                  ]),
                  const SizedBox(height: 8),
                  if (skorBio.cukup)
                    Wrap(spacing: 18, runSpacing: 10, children: [
                      _ringkas('Box', '${skorBio.nilaiBox!.round()}'),
                      _ringkas('Radar', '${skorBio.nilaiRadar!.round()}'),
                      _ringkas('Peringkat',
                          '${peringkat!.peringkat} dari ${peringkat.totalMurid} murid'),
                    ])
                  else
                    Text(
                        'Box ${skorBio.komponenBoxTerisi}/7 · Radar ${skorBio.dimensiRadarTerisi}/10',
                        style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 10),
                  Text('Utama: ${skorBio.utama}',
                      style: const TextStyle(fontSize: 15)),
                  Text('Pendamping: ${skorBio.pendampingTeks}',
                      style: const TextStyle(fontSize: 15)),
                ]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Builder(builder: (context) {
            final review = isi.review;
            Widget bagian(String judul, String isi) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(judul,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: WarnaGrafik.atlet)),
                        const SizedBox(height: 2),
                        Text(isi, style: const TextStyle(fontSize: 15)),
                      ]),
                );
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(kJudulReview,
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  bagian('Latihan (Input)', review.input),
                  bagian('Proses', review.proses),
                  bagian('Progres (Output)', review.progres),
                  bagian('Cara Capai Target', review.capaiTarget),
                ]);
          }),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(kJudulBox, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(kSubBox,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
            const SizedBox(height: 8),
            BoxplotChart(box: profil.box, onTapKomponen: (i) => _detailKomponen(context, i, profil)),
            const SizedBox(height: 6),
            const LegendaGrafik(),
            const SizedBox(height: 6),
            Text(kCatatanBox,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(kJudulRadar, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(kSubRadar(profil.nTimLain),
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
            RadarChart(atlet: profil.radar, timLain: profil.radarTimLain),
            const LegendaGrafik(),
            if (profil.radar.any((v) => v == null))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(kCatatanRadar,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      _kartuPola(context, isi),
    ]);
  }

  // Kartu Pola Grafik: nama pola hasil deteksi dinamis + cerita latihan
  // atletnya. Tap satu pola untuk rincian angka asal polanya.
  Widget _kartuPola(BuildContext context, IsiAtlet isi) {
    final pola = isi.pola;
    final semua = [...pola.box, pola.radar];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(kJudulPola,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          for (final p in semua) ...[
            InkWell(
              onTap: () => _detailPola(context, p),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(p.judul,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: WarnaGrafik.atlet)),
                        ),
                        const Icon(Icons.chevron_right, size: 20),
                      ]),
                      Text(p.nama,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(p.penjelasan,
                          style: const TextStyle(fontSize: 14.5)),
                      const SizedBox(height: 3),
                      Text(p.langkah,
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey.shade800)),
                      if (p.labelPendamping.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          for (final l in p.labelPendamping)
                            Chip(
                              label: Text(l,
                                  style: const TextStyle(fontSize: 12)),
                              visualDensity: VisualDensity.compact,
                            ),
                        ]),
                      ],
                    ]),
              ),
            ),
            if (p != semua.last) const Divider(height: 1),
          ],
        ]),
      ),
    );
  }

  void _detailPola(BuildContext context, PolaHasil p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.judul,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: WarnaGrafik.atlet)),
              Text(p.nama,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(p.penjelasan, style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 6),
              Text(p.langkah, style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 12),
              const Text('Angka asal pola:',
                  style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              for (final r in p.rincian)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('• $r', style: const TextStyle(fontSize: 14.5)),
                ),
            ]),
      ),
    );
  }

  Widget _ringkas(String label, String nilai) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
          Text(nilai, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      );


  void _detailSkorBiometrik(BuildContext context, SkorBiometrik skorBio,
      PeringkatBiometrik? peringkat) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Skor Biometrik',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                  skorBio.cukup
                      ? 'Skor ${skorBio.skor!.round()} · Box ${skorBio.nilaiBox!.round()} · '
                          'Radar ${skorBio.nilaiRadar!.round()} · '
                          'Peringkat ${peringkat!.peringkat} dari ${peringkat.totalMurid} murid'
                      : 'Data Belum Cukup · Box ${skorBio.komponenBoxTerisi}/7 · '
                          'Radar ${skorBio.dimensiRadarTerisi}/10',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Utama: ${skorBio.utama}',
                  style: const TextStyle(fontSize: 15)),
              Text('Pendamping: ${skorBio.pendampingTeks}',
                  style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 12),
              const Text(kRumusSkorBiometrik,
                  style: TextStyle(fontSize: 14.5)),
            ]),
      ),
    );
  }

  void _detailKomponen(BuildContext context, int i, ProfilAtlet profil) {
    final daftar = [...profil.sesiPerBox[i]]
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${kKomponenBoxPanjang[i]} (${kKomponenBox[i]}) · n=${daftar.length} sesi',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Sesi asal grafik ini, terbaru di atas:', style: TextStyle(fontSize: 14)),
            const SizedBox(height: 10),
            Expanded(
              child: daftar.isEmpty
                  ? const Text('Belum ada sesi untuk komponen ini.', style: TextStyle(fontSize: 15))
                  : ListView.builder(
                      controller: controller,
                      itemCount: daftar.length,
                      itemBuilder: (_, j) {
                        final s = daftar[j];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${s.namaLatihan} · ${skorSesi(s).round()}%',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          subtitle: Text('${fmtTanggal(s.tanggal)} · ${s.level.label}\n${rumusSesi(s)}',
                              style: const TextStyle(fontSize: 14)),
                          isThreeLine: true,
                        );
                      },
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

class SiswaPage extends StatefulWidget {
  final AppStore store;
  final VoidCallback keDashboard;
  final VoidCallback bukaPengaturan;
  const SiswaPage({super.key, required this.store, required this.keDashboard, required this.bukaPengaturan});
  @override
  State<SiswaPage> createState() => _SiswaPageState();
}

class _SiswaPageState extends State<SiswaPage> {
  String _cari = '';
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final daftar = store.atlet
        .where((a) => a.nama.toLowerCase().contains(_cari.toLowerCase()))
        .toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formAtlet(context),
        icon: const Icon(Icons.person_add),
        label: const Text('Daftar Murid'),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
        Row(children: [
          Expanded(
            child: TextField(
              decoration: const InputDecoration(
                  labelText: 'Cari murid', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _cari = v),
            ),
          ),
          IconButton(
            tooltip: 'Tema, master latihan, backup',
            icon: const Icon(Icons.settings, size: 28),
            onPressed: widget.bukaPengaturan,
          ),
        ]),
        const SizedBox(height: 12),
        if (daftar.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Kosong(
              judul: 'Tidak ada murid',
              pesan: 'Tap Daftar Murid untuk mendaftarkan murid pertama beserta level Junior/Senior-nya.',
            ),
          ),
        for (final a in daftar)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: WarnaGrafik.atlet.withOpacity(0.18),
                child: Text(a.nama.isEmpty ? '?' : a.nama[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w900, color: WarnaGrafik.atlet)),
              ),
              title: Text(a.nama, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              subtitle: Text('${a.level.label} · ${store.sesiAtlet(a.id).length} sesi · sejak ${fmtTanggal(a.tanggalMulai)}',
                  style: const TextStyle(fontSize: 14)),
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') _formAtlet(context, atlet: a);
                  if (v == 'hapus') _hapusAtlet(context, a);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit / naik kelas')),
                  PopupMenuItem(value: 'hapus', child: Text('Hapus murid')),
                ],
              ),
              onTap: () {
                store.pilihAtlet(a.id);
                widget.keDashboard();
              },
            ),
          ),
      ]),
    );
  }

  Future<void> _formAtlet(BuildContext context, {Atlet? atlet}) async {
    final namaCtrl = TextEditingController(text: atlet?.nama ?? '');
    var level = atlet?.level ?? Level.junior;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(atlet == null ? 'Daftar Murid' : 'Edit Murid'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama murid'), textCapitalization: TextCapitalization.words),
            const SizedBox(height: 14),
            SegmentedButton<Level>(
              segments: const [
                ButtonSegment(value: Level.junior, label: Text('Junior')),
                ButtonSegment(value: Level.senior, label: Text('Senior')),
              ],
              selected: {level},
              onSelectionChanged: (s) => setLocal(() => level = s.first),
            ),
            const SizedBox(height: 8),
            const Text('Level nempel di profil. Naik kelas tidak mengubah skor sesi lama.',
                style: TextStyle(fontSize: 13)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || namaCtrl.text.trim().isEmpty) return;
    if (atlet == null) {
      widget.store.tambahAtlet(Atlet(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        nama: namaCtrl.text.trim(),
        level: level,
      ));
    } else {
      atlet.nama = namaCtrl.text.trim();
      atlet.level = level;
      widget.store.ubahAtlet(atlet);
    }
  }

  Future<void> _hapusAtlet(BuildContext context, Atlet a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus murid?'),
        content: Text('${a.nama} beserta ${widget.store.sesiAtlet(a.id).length} sesinya akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) widget.store.hapusAtlet(a.id);
  }
}
