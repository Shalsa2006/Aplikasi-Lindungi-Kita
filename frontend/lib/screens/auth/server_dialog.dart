import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Atur alamat server API (Laragon). Emulator Android: http://10.0.2.2/lindungikita_api
/// HP asli: http://IP-LAN-PC/lindungikita_api
Future<void> showServerDialog(BuildContext context) async {
  final ctrl = TextEditingController(text: Api.baseUrl);
  String? hasil;
  bool ok = false;
  bool testing = false;
  await showDialog(
    context: context,
    builder: (dctx) => StatefulBuilder(builder: (dctx, setS) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Alamat Server API', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: ctrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'URL API')),
          const SizedBox(height: 10),
          const Text('Emulator Android: http://10.0.2.2/lindungikita_api\nHP asli: http://192.168.x.x/lindungikita_api',
              style: TextStyle(fontSize: 12, color: C.muted)),
          if (hasil != null) ...[
            const SizedBox(height: 10),
            Text(hasil!, style: TextStyle(color: ok ? C.green : C.red, fontWeight: FontWeight.w700)),
          ],
        ]),
        actions: [
          TextButton(
            onPressed: testing
                ? null
                : () async {
                    setS(() => testing = true);
                    final old = Api.baseUrl;
                    Api.baseUrl = ctrl.text.trim();
                    try {
                      await Api.get('/health');
                      ok = true;
                      hasil = 'Terhubung ke server & database.';
                    } on ApiException catch (e) {
                      ok = false;
                      hasil = e.message;
                    }
                    Api.baseUrl = old;
                    setS(() => testing = false);
                  },
            child: Text(testing ? 'Menguji...' : 'Tes koneksi'),
          ),
          FilledButton(
            onPressed: () async {
              await session.setBase(ctrl.text);
              if (dctx.mounted) Navigator.pop(dctx);
              if (context.mounted) toast(context, 'Alamat server disimpan');
            },
            child: const Text('Simpan'),
          ),
        ],
      );
    }),
  );
}
