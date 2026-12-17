// Zona Beladiri — Papan Performa Member (rancangan baru 2026-12-17).
// Light mode selalu. Splash Wingchun sekali saat buka, navbar seketika.
// Grafik dihitung real-time dari sesi mentah (engine.dart).
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'pages.dart';
import 'pages_input.dart';
import 'store.dart';
import 'theme.dart';
import 'widget_sync.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ZonaApp());
}

class ZonaApp extends StatefulWidget {
  const ZonaApp({super.key});
  @override
  State<ZonaApp> createState() => _ZonaAppState();
}

class _ZonaAppState extends State<ZonaApp> {
  final store = AppStore();
  final _shellKey = GlobalKey<_ShellState>();
  static const _channel = MethodChannel('zona_bldr/deeplink');

  @override
  void initState() {
    super.initState();
    store.onBerubah = sinkronWidget;
    store.addListener(_segarkan);
    store.muat();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'buka') {
        _terapkanDeepLink(Map<String, dynamic>.from(call.arguments as Map));
      }
    });
    _channel.invokeMethod<Map>('ruteAwal').then((args) {
      if (args != null) {
        Timer(const Duration(milliseconds: 600), () {
          _terapkanDeepLink(Map<String, dynamic>.from(args));
        });
      }
    }).catchError((_) {});
  }

  void _terapkanDeepLink(Map<String, dynamic> args) {
    final atletId = args['atletId']?.toString();
    final rute = args['rute']?.toString();
    if (atletId != null && store.atlet.any((a) => a.id == atletId)) {
      store.pilihAtlet(atletId);
    }
    if (rute == 'input') {
      _shellKey.currentState?.keTab(2, atletId: atletId);
    } else if (rute == 'dashboard') {
      _shellKey.currentState?.keTab(0);
    }
  }

  void _segarkan() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_segarkan);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = temaDariId(store.temaId);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Zona Beladiri',
      theme: tema.themeData,
      darkTheme: tema.themeData, // dark mode false: gelap pun tetap terang
      themeMode: ThemeMode.light, // light mode always true
      home: SplashSekali(store: store, shellKey: _shellKey),
    );
  }
}

/// Splash DUA tahap hanya SEKALI saat aplikasi dibuka:
/// tahap 1 lambang BABE CLUB 5 detik, tahap 2 Heru Wingchun
/// "Selamat Datang" 4 detik, lalu masuk. Tap layar = langsung masuk.
class SplashSekali extends StatefulWidget {
  final AppStore store;
  final GlobalKey<_ShellState> shellKey;
  const SplashSekali({super.key, required this.store, required this.shellKey});
  @override
  State<SplashSekali> createState() => _SplashSekaliState();
}

class _SplashSekaliState extends State<SplashSekali> {
  int _tahap = 1;
  bool _lewat = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 5), _keTahapDua);
  }

  void _keTahapDua() {
    if (!mounted || _lewat) return;
    setState(() => _tahap = 2);
    _timer = Timer(const Duration(seconds: 4), _masuk);
  }

  void _masuk() {
    _timer?.cancel();
    if (mounted && !_lewat) setState(() => _lewat = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_lewat) return Shell(key: widget.shellKey, store: widget.store);
    final ukuran = MediaQuery.of(context).size;
    // Latar krem sama dengan native splash: menyatu, bukan splash ketiga.
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF9),
      body: GestureDetector(
        onTap: _masuk,
        behavior: HitTestBehavior.opaque,
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 600),
            child: _tahap == 1
                ? Center(
                    key: const ValueKey('splash-babe-club'),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Image.asset('assets/images/logo.png',
                          width: ukuran.width * 0.72,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.sports_martial_arts,
                              size: 140,
                              color: WarnaGrafik.atlet)),
                      const SizedBox(height: 18),
                      const Text('Zona Beladiri',
                          style: TextStyle(
                              fontSize: 30, fontWeight: FontWeight.w900)),
                      const Text('Papan Performa Member',
                          style: TextStyle(fontSize: 16)),
                    ]),
                  )
                : Center(
                    key: const ValueKey('splash-heru-wingchun'),
                    child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset('assets/images/splash.png',
                              height: ukuran.height * 0.52,
                              width: ukuran.width * 0.78,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Image.asset(
                                  'assets/images/logo.png',
                                  width: ukuran.width * 0.6)),
                        ),
                        const SizedBox(height: 20),
                        const Text('Heru Wingchun',
                            style: TextStyle(
                                fontSize: 32, fontWeight: FontWeight.w900)),
                        const Text('Selamat Datang',
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        const Text('dibuat oleh Heru Wingchun.Hapki!!!',
                            style: TextStyle(
                                fontSize: 14, fontStyle: FontStyle.italic)),
                      ]),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  final AppStore store;
  const Shell({super.key, required this.store});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _inputKey = GlobalKey<InputPageState>();

  void keTab(int i, {String? atletId}) {
    if (atletId != null && i == 2) _inputKey.currentState?.siapkanUntuk(atletId);
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final tema = temaDariId(store.temaId);
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(6),
          child: Image.asset('assets/images/logo.png',
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.sports_martial_arts)),
        ),
        title: const Text('Zona Beladiri'),
        actions: [
          IconButton(
            tooltip: 'Tema, master latihan, backup',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => PengaturanPage(store: store))),
          ),
        ],
      ),
      body: tema.latarBuilder(
        child: !store.siap
            ? const Center(child: CircularProgressIndicator())
            : IndexedStack(
                index: _tab,
                children: [
                  DashboardPage(
                    store: store,
                    keInput: () => keTab(2),
                    keSiswa: () => keTab(1),
                    keLaporan: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => LaporanPage(store: store))),
                  ),
                  SiswaPage(
                    store: store,
                    keDashboard: () => keTab(0),
                    bukaPengaturan: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => PengaturanPage(store: store))),
                  ),
                  InputPage(
                    key: _inputKey,
                    store: store,
                    keSiswa: () => keTab(1),
                    keDashboard: () => keTab(0),
                  ),
                  RiwayatPage(store: store),
                ],
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.analytics), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.group), label: 'Siswa'),
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'Input'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
        ],
      ),
    );
  }
}
