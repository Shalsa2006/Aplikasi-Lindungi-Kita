import 'package:flutter/material.dart';
import '../core/session.dart';
import 'admin/admin_shell.dart';
import 'auth/login_screen.dart';
import 'pelapor/pelapor_shell.dart';
import 'petugas/petugas_shell.dart';

/// Memilih beranda sesuai peran akun: pelapor / petugas / admin.
Widget homeForRole() {
  if (!session.loggedIn) return const LoginScreen();
  switch (session.role) {
    case 'admin':
      return const AdminShell();
    case 'petugas':
      return const PetugasShell();
    default:
      return const PelaporShell();
  }
}

void goHome(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder(
      pageBuilder: (_, __, ___) => homeForRole(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ),
    (_) => false,
  );
}
