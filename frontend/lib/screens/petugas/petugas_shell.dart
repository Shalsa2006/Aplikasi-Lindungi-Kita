import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../shared/case_detail.dart';
import '../shared/staff_account.dart';

class PetugasShell extends StatefulWidget {
  const PetugasShell({super.key});
  @override
  State<PetugasShell> createState() => _PetugasShellState();
}

class _PetugasShellState extends State<PetugasShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: const [
        _Antrian(),
        _Darurat(),
        StaffAccount(gradient: gPetugas, roleLabel: 'Petugas / Pendamping', roleIcon: Icons.support_agent_rounded),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox_rounded, color: C.teal), label: 'Antrian Kasus'),
          NavigationDestination(icon: Icon(Icons.sos_outlined), selectedIcon: Icon(Icons.sos_rounded, color: C.red), label: 'Darurat'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded, color: C.teal), label: 'Akun'),
        ],
      ),
    );
  }
}

class _Antrian extends StatefulWidget {
  const _Antrian();
  @override
  State<_Antrian> createState() => _AntrianState();
}

class _AntrianState extends State<_Antrian> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _err;
  String _filter = 'semua';
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await Api.get('/staff/reports');
      if (!mounted) return;
      setState(() {
        _all = (d as List).map((e) => Map<String, dynamic>.from(e)).toList();
        _err = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    }
  }

  int _count(bool Function(Map<String, dynamic>) f) => _all.where(f).length;

  @override
  Widget build(BuildContext context) {
    final list = _all.where((r) {
      if (_filter != 'semua' && r['status'] != _filter) return false;
      if (_q.isNotEmpty) {
        final s = '${r['case_no']} ${r['judul']}'.toLowerCase();
        if (!s.contains(_q.toLowerCase())) return false;
      }
      return true;
    }).toList();

    return Column(children: [
      GradientHeader(
        gradient: gPetugas,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Halo, ${session.nama} 👋', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
          const Text('Antrian kasus yang perlu kamu dampingi', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          Row(children: [
            _mini('Baru', _count((r) => r['status'] == 'diterima'), C.yellow),
            const SizedBox(width: 10),
            _mini('Kritis', _count((r) => r['urgensi'] == 'kritis' && r['status'] != 'selesai'), C.pink),
            const SizedBox(width: 10),
            _mini('Diproses', _count((r) => r['status'] == 'ditangani'), Colors.white),
          ]),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(hintText: 'Cari nomor kasus atau judul', prefixIcon: Icon(Icons.search_rounded)),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: ['semua', ...kStatus].map((s) {
          final sel = _filter == s;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
            child: ChoiceChip(
              label: Text(s == 'semua' ? 'Semua' : statusLabel(s)),
              selected: sel,
              selectedColor: C.teal.op(.2),
              labelStyle: TextStyle(fontWeight: FontWeight.w800, color: sel ? C.teal : C.ink),
              onSelected: (_) => setState(() => _filter = s),
            ),
          );
        }).toList()),
      ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _err != null
                ? ErrorState(_err!, _load)
                : RefreshIndicator(
                    onRefresh: _load,
                    child: list.isEmpty
                        ? ListView(children: const [SizedBox(height: 60), EmptyState(Icons.inbox_rounded, 'Tidak ada kasus', 'Belum ada laporan pada filter ini.')])
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: list.length,
                            itemBuilder: (_, i) => _card(list[i]),
                          ),
                  ),
      ),
    ]);
  }

  Widget _mini(String t, int n, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(color: Colors.white.op(.18), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$n', style: TextStyle(color: c, fontSize: 24, fontWeight: FontWeight.w900)),
            Text(t, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      );

  Widget _card(Map<String, dynamic> r) {
    final k = katOf(r['kategori']);
    final uc = urgensiColor(r['urgensi']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        padding: EdgeInsets.zero,
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => CaseDetailScreen(mode: CaseMode.staff, id: int.parse(r['id'].toString()))));
          _load();
        },
        child: IntrinsicHeight(
          child: Row(children: [
            Container(width: 7, decoration: BoxDecoration(color: uc, borderRadius: const BorderRadius.horizontal(left: Radius.circular(22)))),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(k.icon, size: 18, color: k.color),
                    const SizedBox(width: 6),
                    Text(r['case_no'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: C.muted, fontSize: 12.5)),
                    const Spacer(),
                    Pill(cap(r['urgensi']), uc, icon: Icons.flag_rounded),
                  ]),
                  const SizedBox(height: 6),
                  Text(r['judul'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Pill(statusLabel(r['status']), statusColor(r['status'])),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${r['wilayah'] ?? 'Wilayah -'} • ${fmtDate(r['created_at'], time: false)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12))),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Darurat extends StatefulWidget {
  const _Darurat();
  @override
  State<_Darurat> createState() => _DaruratState();
}

class _DaruratState extends State<_Darurat> {
  late Future<dynamic> _f = Api.get('/staff/sos');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sinyal Darurat (SOS)')),
      body: RefreshIndicator(
        onRefresh: () async => setState(() => _f = Api.get('/staff/sos')),
        child: FutureBuilder<dynamic>(
          future: _f,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return ErrorState(s.error.toString(), () => setState(() => _f = Api.get('/staff/sos')));
            final l = s.data as List;
            if (l.isEmpty) return ListView(children: const [SizedBox(height: 80), EmptyState(Icons.check_circle_rounded, 'Tidak ada sinyal SOS', 'Semuanya tenang saat ini.')]);
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: l.length,
              itemBuilder: (_, i) {
                final m = l[i] as Map;
                final has = m['lat'] != null && m['lng'] != null;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    child: Row(children: [
                      Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(gradient: gSos, shape: BoxShape.circle), child: const Icon(Icons.sos_rounded, color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(fmtDate(m['created_at']), style: const TextStyle(fontWeight: FontWeight.w900)),
                        Text(has ? 'Lokasi kasar: ${m['lat']}, ${m['lng']}' : 'Lokasi tidak tersedia', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        const Text('Identitas tidak ditampilkan', style: TextStyle(color: C.muted, fontSize: 11)),
                      ])),
                      if (has)
                        IconButton(
                          icon: const Icon(Icons.map_rounded, color: C.blue),
                          onPressed: () => launchUrl(Uri.parse('https://maps.google.com/?q=${m['lat']},${m['lng']}'), mode: LaunchMode.externalApplication),
                        ),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
