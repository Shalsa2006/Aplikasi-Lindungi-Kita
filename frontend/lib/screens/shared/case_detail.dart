import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// guest = pelapor tanpa akun (nomor kasus + kode akses)
/// owner = pelapor login, laporan bernama miliknya
/// staff = petugas/pendamping
enum CaseMode { guest, owner, staff }

class CaseDetailScreen extends StatefulWidget {
  final CaseMode mode;
  final int? id;
  final String? caseNo;
  final String? code;
  const CaseDetailScreen({super.key, required this.mode, this.id, this.caseNo, this.code});

  @override
  State<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState extends State<CaseDetailScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);
  Map<String, dynamic>? r;
  String? err;
  bool loading = true;
  bool sending = false;
  bool saving = false;
  final msg = TextEditingController();
  final catatan = TextEditingController();
  final scroll = ScrollController();
  String? newStatus;
  String? newUrgensi;

  bool get isStaff => widget.mode == CaseMode.staff;
  Gradient get grad => isStaff ? gPetugas : gMain;
  Color get accent => isStaff ? C.teal : C.purple;

  @override
  void initState() {
    super.initState();
    load();
  }

  void _apply(dynamic d) {
    r = Map<String, dynamic>.from(d as Map);
    newStatus = r!['status'] as String?;
    newUrgensi = r!['urgensi'] as String?;
    catatan.text = (r!['catatan_petugas'] ?? '') as String;
    err = null;
    loading = false;
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      dynamic d;
      switch (widget.mode) {
        case CaseMode.staff:
          d = await Api.get('/staff/reports/${widget.id}');
          break;
        case CaseMode.owner:
          d = await Api.get('/my-reports/${widget.id}');
          break;
        case CaseMode.guest:
          d = await Api.post('/track', {'case_no': widget.caseNo, 'access_code': widget.code});
          break;
      }
      if (!mounted) return;
      setState(() => _apply(d));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        err = e.message;
        loading = false;
      });
    }
  }

  Future<void> send() async {
    final t = msg.text.trim();
    if (t.isEmpty) return;
    setState(() => sending = true);
    try {
      dynamic d;
      switch (widget.mode) {
        case CaseMode.staff:
          d = await Api.post('/staff/reports/${widget.id}/messages', {'isi': t});
          break;
        case CaseMode.owner:
          d = await Api.post('/my-reports/${widget.id}/messages', {'isi': t});
          break;
        case CaseMode.guest:
          d = await Api.post('/track/message', {'case_no': widget.caseNo, 'access_code': widget.code, 'isi': t});
          break;
      }
      if (!mounted) return;
      msg.clear();
      setState(() => _apply(d));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      });
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> saveStaff() async {
    setState(() => saving = true);
    try {
      final d = await Api.patch('/staff/reports/${widget.id}', {
        'status': newStatus,
        'urgensi': newUrgensi,
        'catatan_petugas': catatan.text.trim(),
      });
      if (!mounted) return;
      setState(() => _apply(d));
      toast(context, 'Perubahan kasus tersimpan');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> openEvidence(Map e) async {
    try {
      final q = widget.mode == CaseMode.guest ? {'case_no': widget.caseNo!, 'code': widget.code!} : null;
      final res = await Api.getRaw('/evidence/${e['id']}', query: q);
      if (!mounted) return;
      final mime = (e['mime'] ?? '').toString();
      showDialog(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e['nama_asli'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 10),
              if (mime.startsWith('image/'))
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 340), child: InteractiveViewer(child: Image.memory(res.bodyBytes))),
                )
              else
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Icon(mime.startsWith('audio/') ? Icons.mic_rounded : Icons.description_rounded, size: 34, color: accent),
                    const SizedBox(width: 12),
                    Expanded(child: Text('$mime\n${(res.bodyBytes.length / 1024).toStringAsFixed(1)} KB berhasil didekripsi dan diverifikasi.')),
                  ]),
                ),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.verified_rounded, color: C.green, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text('SHA-256: ${e['sha256']}', style: const TextStyle(fontSize: 10.5, color: C.muted))),
              ]),
              Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))),
            ]),
          ),
        ),
      );
    } on ApiException catch (x) {
      if (mounted) toast(context, x.message, error: true);
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    msg.dispose();
    catatan.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading && r == null) {
      return Scaffold(appBar: AppBar(title: const Text('Detail Kasus')), body: const Center(child: CircularProgressIndicator()));
    }
    if (r == null) {
      return Scaffold(appBar: AppBar(title: const Text('Detail Kasus')), body: ErrorState(err ?? 'Gagal memuat', load));
    }
    final k = katOf(r!['kategori']);
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: C.bg,
      body: Column(children: [
        if (keyboard)
          SafeArea(
            bottom: false,
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
              Expanded(child: Text(r!['case_no'].toString(), style: const TextStyle(fontWeight: FontWeight.w900))),
            ]),
          )
        else
          GradientHeader(
            gradient: grad,
            padding: const EdgeInsets.fromLTRB(6, 4, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
                Expanded(
                  child: Text(r!['case_no'].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
                IconButton(onPressed: load, icon: const Icon(Icons.refresh_rounded, color: Colors.white)),
              ]),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r!['judul'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    Pill(k.label, Colors.white, icon: k.icon),
                    Pill(statusLabel(r!['status']), Colors.white),
                    Pill('Urgensi: ${cap(r!['urgensi'])}', Colors.white),
                  ]),
                ]),
              ),
            ]),
          ),
        TabBar(
          controller: _tab,
          labelColor: accent,
          indicatorColor: accent,
          unselectedLabelColor: C.muted,
          labelStyle: const TextStyle(fontWeight: FontWeight.w900),
          tabs: const [Tab(text: 'Detail & Status'), Tab(text: 'Chat Aman')],
        ),
        Expanded(child: TabBarView(controller: _tab, children: [_detailTab(), _chatTab()])),
      ]),
    );
  }

  Widget _timeline() {
    final idx = kStatus.indexOf(r!['status'] as String);
    return SoftCard(
      child: Row(
        children: List.generate(kStatus.length, (i) {
          final done = i <= idx;
          final c = done ? statusColor(kStatus[i]) : C.line;
          return Expanded(
            child: Column(children: [
              Row(children: [
                Expanded(child: Container(height: 3, color: i == 0 ? Colors.transparent : (i <= idx ? C.purple.op(.5) : C.line))),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: done ? c : Colors.white, border: Border.all(color: c, width: 2)),
                  child: done ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                ),
                Expanded(child: Container(height: 3, color: i == kStatus.length - 1 ? Colors.transparent : (i < idx ? C.purple.op(.5) : C.line))),
              ]),
              const SizedBox(height: 6),
              Text(statusLabel(kStatus[i]), textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 10.5, fontWeight: done ? FontWeight.w900 : FontWeight.w500, color: done ? C.ink : C.muted)),
            ]),
          );
        }),
      ),
    );
  }

  Widget _info(IconData i, String t, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 18, color: accent),
          const SizedBox(width: 10),
          SizedBox(width: 92, child: Text(t, style: const TextStyle(color: C.muted, fontSize: 13))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
        ]),
      );

  Widget _detailTab() {
    final bukti = (r!['bukti'] as List?) ?? [];
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 40), children: [
        _timeline(),
        const SizedBox(height: 14),
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Kronologi', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 8),
            Text(r!['deskripsi'].toString(), style: const TextStyle(height: 1.45)),
            const Divider(height: 28),
            _info(Icons.event_rounded, 'Kejadian', fmtDate(r!['tanggal_kejadian'], time: false)),
            _info(Icons.place_rounded, 'Lokasi', (r!['lokasi'] ?? '-').toString()),
            _info(Icons.map_rounded, 'Wilayah', (r!['wilayah'] ?? '-').toString()),
            _info(Icons.schedule_rounded, 'Dilaporkan', fmtDate(r!['created_at'])),
            _info(Icons.update_rounded, 'Diperbarui', fmtDate(r!['updated_at'])),
            _info(Icons.person_rounded, 'Pelapor', (r!['anonim'] == 1 || r!['anonim'] == '1') ? 'Anonim' : (r!['pelapor_nama'] ?? 'Bernama').toString()),
            if (r!['petugas_nama'] != null) _info(Icons.support_agent_rounded, 'Pendamping', r!['petugas_nama'].toString()),
          ]),
        ),
        if (!isStaff && (r!['catatan_petugas'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 14),
          SoftCard(
            color: C.teal.op(.08),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.sticky_note_2_rounded, color: C.teal),
              const SizedBox(width: 10),
              Expanded(child: Text('Catatan pendamping:\n${r!['catatan_petugas']}', style: const TextStyle(height: 1.4))),
            ]),
          ),
        ],
        const SectionTitle('Bukti terenkripsi'),
        if (bukti.isEmpty)
          const SoftCard(child: Text('Tidak ada bukti dilampirkan.', style: TextStyle(color: C.muted)))
        else
          ...bukti.map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            final mime = m['mime'].toString();
            final icon = mime.startsWith('image/') ? Icons.image_rounded : (mime.startsWith('audio/') ? Icons.mic_rounded : Icons.description_rounded);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                onTap: () => openEvidence(m),
                child: Row(children: [
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: accent.op(.12), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: accent)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m['nama_asli'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${fmtDate(m['uploaded_at'])} • SHA-256 ${m['sha256'].toString().substring(0, 10)}…', style: const TextStyle(fontSize: 11.5, color: C.muted)),
                    ]),
                  ),
                  const Icon(Icons.lock_rounded, size: 18, color: C.green),
                ]),
              ),
            );
          }),
        if (isStaff) ...[
          const SectionTitle('Tindakan pendamping'),
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Ubah status', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: kStatus.map((s) {
                final sel = newStatus == s;
                return ChoiceChip(
                  label: Text(statusLabel(s)),
                  selected: sel,
                  selectedColor: statusColor(s).op(.2),
                  labelStyle: TextStyle(color: sel ? statusColor(s) : C.ink, fontWeight: FontWeight.w800),
                  onSelected: (_) => setState(() => newStatus = s),
                );
              }).toList()),
              const SizedBox(height: 14),
              const Text('Tingkat urgensi', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: kUrgensi.map((s) {
                final sel = newUrgensi == s;
                return ChoiceChip(
                  label: Text(cap(s)),
                  selected: sel,
                  selectedColor: urgensiColor(s).op(.2),
                  labelStyle: TextStyle(color: sel ? urgensiColor(s) : C.ink, fontWeight: FontWeight.w800),
                  onSelected: (_) => setState(() => newUrgensi = s),
                );
              }).toList()),
              const SizedBox(height: 14),
              TextField(controller: catatan, maxLines: 3, decoration: const InputDecoration(labelText: 'Catatan untuk pelapor (terlihat oleh pelapor)')),
              const SizedBox(height: 14),
              GradientButton(label: 'Simpan perubahan', icon: Icons.save_rounded, gradient: gPetugas, loading: saving, onPressed: saveStaff),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _chatTab() {
    final list = (r!['pesan'] as List?) ?? [];
    final me = isStaff ? 'petugas' : 'pelapor';
    return Column(children: [
      Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: C.yellow.op(.2), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Icon(Icons.lock_rounded, size: 16, color: C.coral),
          const SizedBox(width: 8),
          Expanded(child: Text(isStaff ? 'Identitas pelapor tidak dibuka dalam chat ini.' : 'Chat aman. Pendamping tidak melihat identitasmu bila kamu memilih anonim.', style: const TextStyle(fontSize: 12))),
        ]),
      ),
      Expanded(
        child: list.isEmpty
            ? const EmptyState(Icons.forum_rounded, 'Belum ada pesan', 'Mulai percakapan dengan menulis pesan di bawah.')
            : ListView.builder(
                controller: scroll,
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[i] as Map;
                  final mine = m['sender'] == me;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
                      decoration: BoxDecoration(
                        gradient: mine ? grad : null,
                        color: mine ? null : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(mine ? 18 : 4),
                          bottomRight: Radius.circular(mine ? 4 : 18),
                        ),
                        boxShadow: [BoxShadow(color: Colors.black.op(.05), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine) Text(m['sender'] == 'petugas' ? 'Pendamping' : 'Pelapor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: accent)),
                        Text(m['isi'].toString(), style: TextStyle(color: mine ? Colors.white : C.ink, height: 1.35)),
                        const SizedBox(height: 4),
                        Text(fmtDate(m['created_at']), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : C.muted)),
                      ]),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Row(children: [
            Expanded(child: TextField(controller: msg, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Tulis pesan...', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12)))),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(gradient: grad, shape: BoxShape.circle),
              child: IconButton(
                onPressed: sending ? null : send,
                icon: sending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}
