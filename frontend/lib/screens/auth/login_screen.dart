import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/logo.dart';
import '../home_router.dart';
import '../pelapor/pelapor_shell.dart';
import 'register_screen.dart';
import 'server_dialog.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  bool _hide = true;

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
      toast(context, 'Isi email dan kata sandi dulu ya', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await session.login(_email.text.trim(), _pass.text);
      if (!mounted) return;
      goHome(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _demo(String email, String pass) {
    _email.text = email;
    _pass.text = pass;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          GradientHeader(
            gradient: gMain,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 56),
            child: Column(children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Alamat server',
                  onPressed: () => showServerDialog(context),
                  icon: const Icon(Icons.settings_ethernet_rounded, color: Colors.white),
                ),
              ),
              const LogoFull(size: 92, onDark: true, vertical: true),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -30),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Selamat datang 👋', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: C.ink)),
                  const Text('Masuk untuk melanjutkan', style: TextStyle(color: C.muted)),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.alternate_email_rounded)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    obscureText: _hide,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      labelText: 'Kata sandi',
                      prefixIcon: const Icon(Icons.lock_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GradientButton(label: 'Masuk', icon: Icons.login_rounded, loading: _loading, onPressed: _login),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('Belum punya akun?', style: TextStyle(color: C.muted)),
                    TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                      child: const Text('Daftar', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFFF0F5), Color(0xFFFFF7E6)]),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: C.pink.op(.25)),
                ),
                child: Row(children: [
                  const Icon(Icons.visibility_off_rounded, color: C.pink, size: 30),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Tidak mau pakai akun? Kamu tetap bisa melapor secara anonim dan memantau kasus lewat nomor kasus.',
                        style: TextStyle(color: C.ink, fontSize: 13, height: 1.35)),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: C.purple, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PelaporShell(guest: true))),
                  icon: const Icon(Icons.shield_outlined, color: C.purple),
                  label: const Text('Lapor tanpa akun (anonim)', style: TextStyle(color: C.purple, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 22),
              const Text('AKUN DEMO (tap untuk mengisi otomatis)', style: TextStyle(fontSize: 11, color: C.muted, fontWeight: FontWeight.w800, letterSpacing: .8)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                _chip('Pelapor', Icons.person_rounded, C.purple, () => _demo('pelapor@lindungikita.id', 'Pelapor123!')),
                _chip('Petugas', Icons.support_agent_rounded, C.teal, () => _demo('petugas@lindungikita.id', 'Petugas123!')),
                _chip('Admin', Icons.admin_panel_settings_rounded, C.indigo, () => _demo('admin@lindungikita.id', 'Admin123!')),
              ]),
              const SizedBox(height: 30),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String label, IconData icon, Color color, VoidCallback onTap) => ActionChip(
        avatar: Icon(icon, size: 18, color: color),
        label: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        backgroundColor: color.op(.10),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: onTap,
      );
}
