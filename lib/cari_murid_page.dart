// Halaman pencarian murid (dibuka tap skor di widget homescreen).
import 'package:flutter/material.dart';
import 'cari_murid.dart';
import 'engine.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

/// Halaman pencarian murid (dibuka tap skor di widget homescreen).
/// Ketik nama -> saran auto-complete -> tap nama: murid terpilih,
/// dashboard dan widget mengikuti murid itu.
class CariMuridPage extends StatefulWidget {
  final AppStore store;
  const CariMuridPage({super.key, required this.store});
  @override
  State<CariMuridPage> createState() => _CariMuridPageState();
}

class _CariMuridPageState extends State<CariMuridPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final saran = saranMurid(store.atlet, _query);
    final peringkat = hitungPeringkatBiometrik(store.atlet, store.sesi);
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Murid')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama murid',
              hintText: 'Ketik nama, saran muncul',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: saran.isEmpty
              ? const Center(child: Text('Nama tidak ditemukan'))
              : ListView.builder(
                  itemCount: saran.length,
                  itemBuilder: (_, i) {
                    final a = saran[i];
                    final p = peringkat[a.id];
                    return Card(
                      margin:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              WarnaGrafik.atlet.withOpacity(0.18),
                          child: Text(
                              a.nama.isEmpty ? '?' : a.nama[0].toUpperCase(),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: WarnaGrafik.atlet)),
                        ),
                        title: Text(a.nama,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                        subtitle: Text(p == null
                            ? '${a.level.label} · Data Belum Cukup'
                            : '${a.level.label} · Skor ${p.skor.round()} · '
                                'Peringkat ${p.peringkat} dari ${p.totalMurid}'),
                        onTap: () {
                          store.pilihAtlet(a.id);
                          Navigator.pop(context, a.id);
                        },
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
