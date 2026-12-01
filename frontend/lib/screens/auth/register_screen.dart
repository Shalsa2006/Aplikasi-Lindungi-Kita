import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/logo.dart';
import '../home_router.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _loading = false;
  bool _hide = true;

  Future<void> _submit() async {
    final e = _email.text.trim();
    if (_nama.text.trim().isEmpty || e.isEmpty) return toast(context, 'Nama dan email wajib diisi', error: true);
    if (!e.contains('@') || !e.contains('.')) return toast(context, 'Format email belum benar', error: true);
    if (_pass.text.length < 6) return toast(context, 'Kata sandi minimal 6 karakter', error: true);
    if (_pass.text != _pass2.text) return toast(context, 'Konfirmasi kata sandi tidak sama', error: true);
    setState(() => _loading = true);
    try {
      await session.register(_nama.text.trim(), e, _hp.text.trim(), _pass.text);
      if (!mounted) return;
      goHome(context);
    } on ApiException catch (x) {
      if (mounted) toast(context, x.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          GradientHeader(
            gradient: gMain,
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 50),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Padding(
                padding: EdgeInsets.only(left: 12),
                child: Row(children: [
                  LogoMark(size: 52, onDark: true),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Buat Akun', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                      Text('Akun pelapor untuk memantau laporanmu', style: TextStyle(color: Colors.white70)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  TextField(controller: _nama, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nama (boleh nama samaran)', prefixIcon: Icon(Icons.person_rounded))),
                  const SizedBox(height: 12),
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.alternate_email_rounded))),
                  const SizedBox(height: 12),
                  TextField(controller: _hp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'No. HP (opsional)', prefixIcon: Icon(Icons.phone_rounded))),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    obscureText: _hide,
                    decoration: InputDecoration(
                      labelText: 'Kata sandi',
                      prefixIcon: const Icon(Icons.lock_rounded),
                      suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded), onPressed: () => setState(() => _hide = !_hide)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _pass2, obscureText: _hide, decoration: const InputDecoration(labelText: 'Ulangi kata sandi', prefixIcon: Icon(Icons.lock_outline_rounded))),
                  const SizedBox(height: 18),
                  GradientButton(label: 'Daftar & Masuk', icon: Icons.check_circle_rounded, loading: _loading, onPressed: _submit),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: C.teal.op(.10), borderRadius: BorderRadius.circular(14)),
                    child: const Row(children: [
                      Icon(Icons.info_rounded, color: C.teal, size: 20),
                      SizedBox(width: 8),
                      Expanded(child: Text('Akun petugas/pendamping dibuat oleh Admin. Pendaftaran di sini khusus untuk pelapor.', style: TextStyle(fontSize: 12.5, color: C.ink))),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
