import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../shared/staff_account.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: const [
        _Dashboard(),
        _PetugasMgmt(),
        _Audit(),
        StaffAccount(gradient: gAdmin, roleLabel: 'Administrator', roleIcon: Icons.admin_panel_settings_rounded),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded, color: C.indigo), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded, color: C.indigo), label: 'Petugas'),
          NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check_rounded, color: C.indigo), label: 'Audit'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded, color: C.indigo), label: 'Akun'),
        ],
      ),
    );
  }
}

List<MapEntry<String, int>> _entries(List l, String key, {String Function(String)? label}) =>
    l.map((e) => MapEntry(label != null ? label(e[key].toString()) : e[key].toString(), int.parse(e['jumlah'].toString()))).toList();

class _Dashboard extends StatefulWidget {
  const _Dashboard();
  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  late Future<dynamic> _f = Api.get('/admin/stats');

  void _reload() => setState(() => _f = Api.get('/admin/stats'));

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<dynamic>(
        future: _f,
        builder: (_, s) {
          return ListView(padding: EdgeInsets.zero, children: [
            GradientHeader(
              gradient: gAdmin,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Halo, ${session.nama} 👋', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                const Text('Statistik kasus (data agregat, tanpa identitas)', style: TextStyle(color: Colors.white70)),
              ]),
            ),
            if (s.connectionState != ConnectionState.done)
              const Padding(padding: EdgeInsets.all(50), child: Center(child: CircularProgressIndicator()))
            else if (s.hasError)
              SizedBox(height: 300, child: ErrorState(s.error.toString(), _reload))
            else
              _body(s.data as Map),
          ]);
        },
      ),
    );
  }

  Widget _body(Map d) {
    final status = {for (final e in d['per_status'] as List) e['status'].toString(): int.parse(e['jumlah'].toString())};
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: [
            StatTile('Total laporan', '${d['total']}', Icons.inbox_rounded, C.purple),
            StatTile('Selesai', '${status['selesai'] ?? 0}', Icons.task_alt_rounded, C.green),
            StatTile('Petugas aktif', '${d['jumlah_petugas']}', Icons.support_agent_rounded, C.teal),
            StatTile('Sinyal SOS', '${d['sos_total']}', Icons.sos_rounded, C.red),
          ],
        ),
        const SectionTitle('Status kasus'),
        SoftCard(child: BarList(items: kStatus.map((s) => MapEntry(statusLabel(s), status[s] ?? 0)).toList(), color: C.indigo)),
        const SectionTitle('Jenis kasus'),
        SoftCard(child: BarList(items: _entries(d['per_kategori'], 'kategori', label: (k) => katOf(k).label), color: C.pink)),
        const SectionTitle('Tingkat urgensi'),
        SoftCard(child: BarList(items: _entries(d['per_urgensi'], 'urgensi', label: cap), color: C.coral)),
        const SectionTitle('Sebaran per wilayah'),
        SoftCard(child: BarList(items: _entries(d['per_wilayah'], 'wilayah'), color: C.teal)),
        const SectionTitle('Laporan 7 hari terakhir'),
        SoftCard(child: BarList(items: _entries(d['per_hari'], 'tanggal', label: (t) => fmtDate(t, time: false)), color: C.blue)),
      ]),
    );
  }
}

class _PetugasMgmt extends StatefulWidget {
  const _PetugasMgmt();
  @override
  State<_PetugasMgmt> createState() => _PetugasMgmtState();
}

class _PetugasMgmtState extends State<_PetugasMgmt> {
  late Future<dynamic> _f = Api.get('/admin/staff');

  void _reload() => setState(() => _f = Api.get('/admin/staff'));

  Future<void> _add() async {
    final nama = TextEditingController();
    final email = TextEditingController();
    final hp = TextEditingController();
    final inst = TextEditingController();
    final pass = TextEditingController();
    String? wil;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text('Tambah petugas / pendamping', style: TextStyle(fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nama, decoration: const InputDecoration(labelText: 'Nama lengkap')),
              const SizedBox(height: 10),
              TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 10),
              TextField(controller: hp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'No. HP')),
              const SizedBox(height: 10),
              TextField(controller: inst, decoration: const InputDecoration(labelText: 'Instansi (mis. UPTD PPA)')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: wil,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Wilayah'),
                items: kWilayah.map((w) => DropdownMenuItem(value: w, child: Text(w))).toList(),
                onChanged: (v) => setS(() => wil = v),
              ),
              const SizedBox(height: 10),
              TextField(controller: pass, decoration: const InputDecoration(labelText: 'Kata sandi awal (min. 6)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Api.post('/admin/staff', {'nama': nama.text, 'email': email.text, 'no_hp': hp.text, 'instansi': inst.text, 'wilayah': wil ?? '', 'password': pass.text});
      if (mounted) {
        toast(context, 'Akun petugas dibuat');
        _reload();
      }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _resetPass(int id) async {
    final p = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Reset kata sandi', style: TextStyle(fontWeight: FontWeight.w900)),
        content: TextField(controller: p, decoration: const InputDecoration(labelText: 'Kata sandi baru (min. 6)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Reset')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.patch('/admin/users/$id', {'password': p.text});
      if (mounted) toast(context, 'Kata sandi diubah');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _toggle(int id, bool v) async {
    try {
      await Api.patch('/admin/users/$id', {'aktif': v ? '1' : '0'});
      if (mounted) _reload();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Petugas')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.indigo,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<dynamic>(
          future: _f,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return ErrorState(s.error.toString(), _reload);
            final l = s.data as List;
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
              itemCount: l.length,
              itemBuilder: (_, i) {
                final m = Map<String, dynamic>.from(l[i] as Map);
                final isAdmin = m['role'] == 'admin';
                final aktif = m['aktif'].toString() == '1';
                final id = int.parse(m['id'].toString());
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    child: Row(children: [
                      CircleAvatar(
                        backgroundColor: (isAdmin ? C.indigo : C.teal).op(.14),
                        child: Icon(isAdmin ? Icons.admin_panel_settings_rounded : Icons.support_agent_rounded, color: isAdmin ? C.indigo : C.teal),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m['nama'].toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text(m['email'].toString(), style: const TextStyle(color: C.muted, fontSize: 12)),
                          Text([m['instansi'], m['wilayah']].where((e) => e != null && e.toString().isNotEmpty).join(' • '), style: const TextStyle(color: C.muted, fontSize: 12)),
                          const SizedBox(height: 4),
                          Pill(isAdmin ? 'Admin' : (aktif ? 'Aktif' : 'Nonaktif'), isAdmin ? C.indigo : (aktif ? C.green : C.red)),
                        ]),
                      ),
                      if (!isAdmin) ...[
                        IconButton(tooltip: 'Reset sandi', icon: const Icon(Icons.key_rounded, color: C.muted), onPressed: () => _resetPass(id)),
                        Switch(value: aktif, activeColor: C.teal, onChanged: (v) => _toggle(id, v)),
                      ],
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

class _Audit extends StatefulWidget {
  const _Audit();
  @override
  State<_Audit> createState() => _AuditState();
}

class _AuditState extends State<_Audit> {
  late Future<dynamic> _f = Api.get('/admin/audit');

  void _reload() => setState(() => _f = Api.get('/admin/audit'));

  IconData _icon(String a) {
    if (a.startsWith('login')) return Icons.login_rounded;
    if (a == 'sos') return Icons.sos_rounded;
    if (a == 'laporan_baru') return Icons.note_add_rounded;
    if (a.contains('petugas')) return Icons.badge_rounded;
    if (a == 'bukti_dibuka') return Icons.lock_open_rounded;
    return Icons.history_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Audit Aktivitas')),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<dynamic>(
          future: _f,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return ErrorState(s.error.toString(), _reload);
            final l = s.data as List;
            if (l.isEmpty) return ListView(children: const [SizedBox(height: 80), EmptyState(Icons.fact_check_rounded, 'Belum ada aktivitas', 'Log akan muncul di sini.')]);
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: l.length,
              itemBuilder: (_, i) {
                final m = l[i] as Map;
                final bad = m['aksi'].toString().contains('gagal');
                final col = bad ? C.red : C.indigo;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SoftCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: col.op(.12), borderRadius: BorderRadius.circular(12)), child: Icon(_icon(m['aksi'].toString()), color: col, size: 20)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m['aksi'].toString().replaceAll('_', ' '), style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text('${m['pengguna'] ?? 'Anonim/tamu'}${m['detail'] != null ? ' • ${m['detail']}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12)),
                          Text('${fmtDate(m['created_at'])} • IP ${m['ip'] ?? '-'}', style: const TextStyle(color: C.muted, fontSize: 11)),
                        ]),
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
