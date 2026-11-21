import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/siap_ui.dart';
import 'semester_detail_view.dart';

class SemesterManagementView extends StatefulWidget {
  const SemesterManagementView({super.key});

  @override
  State<SemesterManagementView> createState() => _SemesterManagementViewState();
}

class _SemesterManagementViewState extends State<SemesterManagementView> {

  void _addSemesterDialog(BuildContext context) {
    final nameController = TextEditingController();
    bool autoGenerateClasses = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: siapJudulDialog('Tambah Semester Baru'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: siapInput(hint: 'Nama Semester (cth: Genap 2026)'),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                  decoration: BoxDecoration(color: SiapWarna.indigoMuda, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Generate Kelas Otomatis',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks)),
                            SizedBox(height: 4),
                            Text('Salin semua kelas dari semester sebelumnya ke semester ini.',
                                style: TextStyle(fontSize: 13, color: SiapWarna.teksAbu, height: 1.35)),
                          ],
                        ),
                      ),
                      Switch(
                        value: autoGenerateClasses,
                        activeThumbColor: Colors.white,
                        activeTrackColor: SiapWarna.indigo,
                        onChanged: (bool value) {
                          setState(() => autoGenerateClasses = value);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              siapTombolBatal(ctx),
              ElevatedButton(
                style: siapTombol(SiapWarna.indigo, tinggi: 48),
                onPressed: () async {
                  if (nameController.text.isEmpty) return;

                  // KUNCI ANTI NYANGKUT: Simpan Navigator & Messenger di awal
                  final navigator = Navigator.of(ctx, rootNavigator: true);
                  final messenger = ScaffoldMessenger.of(ctx);

                  showDialog(
                    context: ctx,
                    barrierDismissible: false,
                    builder: (c) => const Center(child: CircularProgressIndicator())
                  );

                  try {
                    final db = FirebaseFirestore.instance;

                    QuerySnapshot oldSemesters = await db.collection('semesters').where('status', isEqualTo: 'Aktif').get();
                    String? oldSemesterId;
                    if (oldSemesters.docs.isNotEmpty) {
                      oldSemesterId = oldSemesters.docs.first.id;
                      await db.collection('semesters').doc(oldSemesterId).update({'status': 'Arsip'});
                    }

                    DocumentReference newSemesterRef = await db.collection('semesters').add({
                      'name': nameController.text.trim(),
                      'status': 'Aktif',
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    if (autoGenerateClasses && oldSemesterId != null) {
                      QuerySnapshot oldClasses = await db.collection('classes').where('semesterId', isEqualTo: oldSemesterId).get();

                      for (var oldClass in oldClasses.docs) {
                        Map<String, dynamic> classData = oldClass.data() as Map<String, dynamic>;
                        classData['semesterId'] = newSemesterRef.id;
                        classData['createdAt'] = FieldValue.serverTimestamp();
                        classData.remove('id');

                        DocumentReference newlyCreatedClass = await db.collection('classes').add(classData);
                        await newlyCreatedClass.update({'id': newlyCreatedClass.id});
                      }
                    }

                    navigator.pop(); // Tutup Loading
                    navigator.pop(); // Tutup Form
                    messenger.showSnackBar(const SnackBar(content: Text('Semester & Kelas berhasil dibuat!'), backgroundColor: Colors.green));

                  } catch (e) {
                    navigator.pop(); // Tutup Loading
                    messenger.showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                  }
                },
                child: const Text('Simpan'),
              )
            ],
          );
        }
      ),
    );
  }

  Future<void> _arsipkan(BuildContext context, String id, String nama) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.archive_outlined,
      warna: SiapWarna.oranye,
      judul: 'Arsipkan Semester?',
      isi: 'Semester "$nama" akan dipindahkan ke Arsip.',
      labelOk: 'Arsipkan',
    );
    if (ok) FirebaseFirestore.instance.collection('semesters').doc(id).update({'status': 'Arsip'});
  }

  Future<void> _aktifkan(BuildContext context, String id, String nama) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.restore,
      warna: SiapWarna.indigo,
      judul: 'Aktifkan Semester?',
      isi: 'Jadikan semester "$nama" aktif kembali?',
      labelOk: 'Aktifkan',
    );
    if (ok) FirebaseFirestore.instance.collection('semesters').doc(id).update({'status': 'Aktif'});
  }

  Future<void> _hapus(BuildContext context, String semesterId) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.delete_outline,
      warna: SiapWarna.merah,
      judul: 'Hapus Semester Permanen?',
      isi: 'Anda yakin ingin menghapus semester beserta SEMUA data di dalamnya?',
      labelOk: 'Hapus',
    );
    if (!ok || !context.mounted) return;

    // KUNCI ANTI NYANGKUT: Simpan Navigator & Messenger di awal sebelum async
    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);

    // Munculkan Loading Screen
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator())
    );

    try {
      final db = FirebaseFirestore.instance;

      // Hapus kelas, siswa, dan jadwal terkait
      final classesSnap = await db.collection('classes').where('semesterId', isEqualTo: semesterId).get();
      for (var classDoc in classesSnap.docs) {
        final classId = classDoc.id;

        final studentsSnap = await db.collection('classes').doc(classId).collection('students').get();
        for (var studentDoc in studentsSnap.docs) {
          await studentDoc.reference.delete();
        }

        final schedulesSnap = await db.collection('schedules').where('classId', isEqualTo: classId).get();
        for (var scheduleDoc in schedulesSnap.docs) {
          await scheduleDoc.reference.delete();
        }

        await classDoc.reference.delete();
      }

      // Hapus semester
      await db.collection('semesters').doc(semesterId).delete();

      // Tutup Loading dengan aman (walau layar di belakangnya sudah hancur)
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Sapu Bersih Sukses! Data dihapus.'), backgroundColor: Colors.green)
      );
    } catch (e) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menghapus data: $e'), backgroundColor: Colors.red)
      );
    }
  }

  void _bukaDetail(BuildContext context, String id, String nama) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => SemesterDetailView(semesterId: id, semesterName: nama)));
  }

  Widget _kartuAktif(BuildContext context, QueryDocumentSnapshot doc, String nama) {
    return SiapKartu(
      garisTepi: SiapWarna.indigoGaris,
      onTap: () => _bukaDetail(context, doc.id, nama),
      child: Row(
        children: [
          const SiapIkonKotak(ikon: Icons.account_balance_outlined, ukuran: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(nama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: SiapWarna.teks)),
                    const SiapPil(teks: '● Aktif', warna: SiapWarna.hijau, latar: SiapWarna.hijauMuda),
                  ],
                ),
                const SizedBox(height: 2),
                const Text('Semester berjalan', style: TextStyle(color: SiapWarna.teksAbu, fontSize: 15)),
                const SizedBox(height: 10),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: SiapWarna.oranyeMuda,
                    foregroundColor: SiapWarna.oranye,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  onPressed: () => _arsipkan(context, doc.id, nama),
                  icon: const Icon(Icons.archive_outlined, size: 20),
                  label: const Text('Arsipkan'),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: SiapWarna.teksAbu),
        ],
      ),
    );
  }

  Widget _kartuArsip(BuildContext context, QueryDocumentSnapshot doc, String nama) {
    return SiapKartu(
      warna: SiapWarna.abuMuda,
      onTap: () => _bukaDetail(context, doc.id, nama),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SiapIkonKotak(ikon: Icons.account_balance_outlined, warna: SiapWarna.teksAbu, latar: Color(0xFFE2E3EA), ukuran: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(nama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: SiapWarna.teksAbu)),
                    const SiapPil(teks: 'Arsip', ikon: Icons.archive_outlined, warna: SiapWarna.teksAbu, latar: Color(0xFFE2E3EA)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: SiapWarna.teksAbu),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: SiapWarna.indigo,
                  textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
                ),
                onPressed: () => _aktifkan(context, doc.id, nama),
                icon: const Icon(Icons.restore, size: 20),
                label: const Text('Aktifkan Kembali'),
              ),
              const Spacer(),
              SiapTombolIkon(
                ikon: Icons.delete_outline,
                tooltip: 'Hapus Semester',
                latar: SiapWarna.merahMuda,
                onPressed: () => _hapus(context, doc.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiapWarna.latar,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSemesterDialog(context),
        backgroundColor: SiapWarna.indigo,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Semester', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('semesters').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const SiapKosong(
              ikon: Icons.calendar_today_outlined,
              judul: 'Tidak ada semester.',
              keterangan: 'Silakan tambah semester baru.',
            );
          }

          final semua = snapshot.data!.docs;
          final aktif = semua.where((d) => (d.data() as Map<String, dynamic>)['status'] == 'Aktif').toList();
          final arsip = semua.where((d) => (d.data() as Map<String, dynamic>)['status'] != 'Aktif').toList();
          String namaDari(QueryDocumentSnapshot d) => ((d.data() as Map<String, dynamic>)['name'] ?? '-').toString();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
            children: [
              ...aktif.map((d) => _kartuAktif(context, d, namaDari(d))),
              const SizedBox(height: 12),
              SiapJudulBagian(
                'Riwayat Semester',
                keterangan: arsip.isEmpty ? 'Belum ada semester yang diarsipkan.' : null,
              ),
              const SizedBox(height: 12),
              ...arsip.map((d) => _kartuArsip(context, d, namaDari(d))),
            ],
          );
        },
      ),
    );
  }
}
