import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/siap_ui.dart';

class InboxAdminView extends StatefulWidget {
  const InboxAdminView({super.key});

  @override
  State<InboxAdminView> createState() => _InboxAdminViewState();
}

class _InboxAdminViewState extends State<InboxAdminView> {
  /// Filter tampilan: Semua | Menunggu | Selesai (data tidak berubah).
  String _filter = 'Semua';

  Future<void> _selesaikanLaporan(BuildContext context, String docId) async {
    final konfirmasi = await siapKonfirmasi(
      context,
      ikon: Icons.check,
      warna: SiapWarna.hijau,
      judul: 'Tandai Selesai?',
      isi: 'Apakah Anda sudah mereset akun pengguna ini di tab Pengguna?',
      labelOk: 'Ya, Selesai',
    );

    if (konfirmasi == true) {
      await FirebaseFirestore.instance.collection('laporan_bantuan').doc(docId).update({'status': 'Selesai'});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan ditandai selesai!'), backgroundColor: Colors.green));
      }
    }
  }

  Widget _ringkasan(IconData ikon, String label, int jumlah, Color warna, Color latar) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            SiapIkonKotak(ikon: ikon, warna: warna, latar: Colors.white, ukuran: 42, bulat: true),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: warna, fontWeight: FontWeight.w700, fontSize: 15)),
                Text('$jumlah', style: TextStyle(color: warna, fontWeight: FontWeight.w800, fontSize: 22)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label) {
    final aktif = _filter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: aktif,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = label),
        selectedColor: SiapWarna.indigo,
        backgroundColor: Colors.white,
        side: BorderSide(color: aktif ? SiapWarna.indigo : SiapWarna.garis),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        labelStyle: TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: aktif ? Colors.white : SiapWarna.teks,
        ),
      ),
    );
  }

  Widget _kartuLaporan(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final isMenunggu = data['status'] == 'Menunggu';
    final tanggalDate = (data['tanggal'] as Timestamp?)?.toDate();
    final waktuStr = tanggalDate != null ? DateFormat('d MMM y, HH.mm', 'id_ID').format(tanggalDate) : '-';
    final warnaTeks = isMenunggu ? SiapWarna.teks : SiapWarna.teksAbu;

    return SiapKartu(
      garisKiri: isMenunggu ? SiapWarna.merah : const Color(0xFF81C784),
      warna: isMenunggu ? Colors.white : const Color(0xFFFBFBFD),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(data['nama'] ?? '-',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: warnaTeks)),
              ),
              SiapPil(
                teks: (data['status'] ?? '-').toString(),
                ikon: isMenunggu ? Icons.schedule : Icons.check_circle_outline,
                warna: isMenunggu ? SiapWarna.merah : SiapWarna.hijau,
                latar: isMenunggu ? SiapWarna.merahMuda : SiapWarna.hijauMuda,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('ID: ${data['nomor_induk'] ?? '-'}',
              style: TextStyle(color: warnaTeks, fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 2),
          Text(waktuStr, style: const TextStyle(color: SiapWarna.teksAbu, fontSize: 14)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: SiapWarna.garis),
          ),
          const Text('Pesan Keluhan:', style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: SiapWarna.latar, borderRadius: BorderRadius.circular(12)),
            child: Text(data['pesan'] ?? '-', style: TextStyle(fontSize: 16, color: warnaTeks)),
          ),
          if (isMenunggu) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: siapTombol(SiapWarna.hijau, tinggi: 50),
                onPressed: () => _selesaikanLaporan(context, doc.id),
                icon: const Icon(Icons.check),
                label: const Text('Tandai Selesai'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiapWarna.latar,
      appBar: siapAppBar('Kotak Masuk Laporan'),
      body: StreamBuilder<QuerySnapshot>(
        // Mengambil data dari terbaru ke terlama
        stream: FirebaseFirestore.instance.collection('laporan_bantuan').orderBy('tanggal', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const SiapKosong(
              ikon: Icons.inbox_outlined,
              judul: 'Belum ada laporan masuk.',
              keterangan: 'Laporan dari guru akan muncul di sini.',
            );
          }

          final laporan = snapshot.data!.docs;
          String statusDari(QueryDocumentSnapshot d) => ((d.data() as Map<String, dynamic>)['status'] ?? '').toString();
          final menunggu = laporan.where((d) => statusDari(d) == 'Menunggu').length;
          final selesai = laporan.where((d) => statusDari(d) == 'Selesai').length;
          final tampil = _filter == 'Semua' ? laporan : laporan.where((d) => statusDari(d) == _filter).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Row(
                children: [
                  _ringkasan(Icons.schedule, 'Menunggu', menunggu, SiapWarna.merah, SiapWarna.merahMuda),
                  const SizedBox(width: 12),
                  _ringkasan(Icons.check_circle_outline, 'Selesai', selesai, SiapWarna.hijau, SiapWarna.hijauMuda),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [_chip('Semua'), _chip('Menunggu'), _chip('Selesai')]),
              ),
              const SizedBox(height: 14),
              if (tampil.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Text('Tidak ada laporan dengan status ini.',
                      textAlign: TextAlign.center, style: TextStyle(color: SiapWarna.teksAbu, fontSize: 15)),
                ),
              ...tampil.map((d) => _kartuLaporan(context, d)),
            ],
          );
        },
      ),
    );
  }
}
