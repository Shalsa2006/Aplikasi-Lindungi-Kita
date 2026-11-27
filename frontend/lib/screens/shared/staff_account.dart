import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';
import '../auth/server_dialog.dart';

/// Halaman akun untuk Petugas dan Admin.
class StaffAccount extends StatelessWidget {
  final Gradient gradient;
  final String roleLabel;
  final IconData roleIcon;
  const StaffAccount({super.key, required this.gradient, required this.roleLabel, required this.roleIcon});

  @override
  Widget build(BuildContext context) {
    final u = session.user ?? {};
    Widget row(IconData i, String t, String? v) => (v == null || v.isEmpty)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Icon(i, size: 18, color: C.muted),
              const SizedBox(width: 10),
              Text('$t  ', style: const TextStyle(color: C.muted)),
              Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w700))),
            ]),
          );
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(24)),
          child: Row(children: [
            CircleAvatar(radius: 30, backgroundColor: Colors.white, child: Icon(roleIcon, size: 30, color: C.ink)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(session.nama, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                Text((u['email'] ?? '').toString(), style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Pill(roleLabel, Colors.white, icon: roleIcon),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        SoftCard(
          child: Column(children: [
            row(Icons.apartment_rounded, 'Instansi', u['instansi']?.toString()),
            row(Icons.map_rounded, 'Wilayah', u['wilayah']?.toString()),
            row(Icons.phone_rounded, 'No. HP', u['no_hp']?.toString()),
          ]),
        ),
        const SectionTitle('Pengaturan'),
        SoftCard(
          onTap: () => showServerDialog(context),
          child: const Row(children: [
            Icon(Icons.settings_ethernet_rounded, color: C.purple),
            SizedBox(width: 12),
            Expanded(child: Text('Alamat server API', style: TextStyle(fontWeight: FontWeight.w800))),
            Icon(Icons.chevron_right_rounded),
          ]),
        ),
        const SizedBox(height: 10),
        SoftCard(
          onTap: () async {
            if (!await confirm(context, 'Keluar dari akun?', 'Kamu bisa masuk lagi kapan saja.', ok: 'Keluar')) return;
            await session.logout();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
          },
          child: const Row(children: [
            Icon(Icons.logout_rounded, color: C.red),
            SizedBox(width: 12),
            Expanded(child: Text('Keluar', style: TextStyle(fontWeight: FontWeight.w800, color: C.red))),
          ]),
        ),
      ]),
    );
  }
}
