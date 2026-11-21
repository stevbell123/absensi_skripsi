import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/siap_ui.dart';
import '../../../core/utils/nis_siswa.dart';
import 'student_performance_view.dart'; // PASTI KAN NAMA FILE INI BENAR

class HomeroomDashboardView extends StatefulWidget {
  const HomeroomDashboardView({super.key});

  @override
  State<HomeroomDashboardView> createState() => _HomeroomDashboardViewState();
}

class _HomeroomDashboardViewState extends State<HomeroomDashboardView> {
  /// Kata pencarian nama (hanya menyaring tampilan).
  String _cari = '';

  Widget _kartuKelas(String className, int? jumlahSiswa) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [SiapWarna.indigo, Color(0xFF5C6BC0)]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: siapBayangan,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kelas Binaan Anda', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(className, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                if (jumlahSiswa != null)
                  Text('$jumlahSiswa siswa', style: const TextStyle(color: Colors.white70, fontSize: 15)),
              ],
            ),
          ),
          const SiapIkonKotak(ikon: Icons.admin_panel_settings_outlined, latar: Colors.white, ukuran: 60),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) return const Scaffold(body: Center(child: Text('Belum login.')));

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      body: StreamBuilder<QuerySnapshot>(
        // Mencari kelas binaannya
        stream: FirebaseFirestore.instance.collection('classes').where('homeroomTeacherId', isEqualTo: currentUserId).snapshots(),
        builder: (context, classSnapshot) {
          if (classSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          if (!classSnapshot.hasData || classSnapshot.data!.docs.isEmpty) {
            return const SiapKosong(
              ikon: Icons.admin_panel_settings_outlined,
              judul: 'Anda belum ditugaskan menjadi Wali Kelas.',
              keterangan: 'Hubungi Admin untuk penugasan kelas binaan.',
            );
          }

          final classDoc = classSnapshot.data!.docs.first;
          final classData = classDoc.data() as Map<String, dynamic>;
          final classId = classDoc.id;
          final className = classData['name'] ?? 'Kelas';
          final semesterId = classData['semesterId'] ?? '';

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('classes').doc(classId).collection('students').orderBy('name').snapshots(),
            builder: (context, studentSnapshot) {
              final semua = studentSnapshot.data?.docs ?? [];
              final kunci = _cari.trim().toLowerCase();
              final students = kunci.isEmpty
                  ? semua
                  : semua.where((d) => ((d.data() as Map<String, dynamic>)['name'] ?? '').toString().toLowerCase().contains(kunci)).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  const Text('Dashboard Wali Kelas',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
                  const SizedBox(height: 14),
                  _kartuKelas(className, studentSnapshot.hasData ? semua.length : null),
                  const SizedBox(height: 16),

                  if (studentSnapshot.connectionState == ConnectionState.waiting)
                    const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
                  else if (semua.isEmpty)
                    const SiapKosong(ikon: Icons.groups_outlined, judul: 'Belum ada siswa di kelas ini.')
                  else ...[
                    TextField(
                      decoration: siapInput(hint: 'Cari nama siswa', ikon: Icons.search),
                      onChanged: (v) => setState(() => _cari = v),
                    ),
                    const SizedBox(height: 14),
                    if (students.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Text('Tidak ada siswa yang cocok.',
                            textAlign: TextAlign.center, style: TextStyle(color: SiapWarna.teksAbu, fontSize: 15)),
                      ),
                    ...students.map((doc) {
                      final student = doc.data() as Map<String, dynamic>;

                      student['studentId'] = doc.id;
                      student['classId'] = classId;
                      student['className'] = className;

                      final nama = (student['name'] ?? '').toString();
                      final nis = nisDariDataSiswa(student);

                      void bukaRekap() {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StudentPerformanceView(studentData: student, semesterId: semesterId),
                          ),
                        );
                      }

                      return SiapKartu(
                        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                        margin: const EdgeInsets.only(bottom: 10),
                        onTap: bukaRekap,
                        child: Row(
                          children: [
                            SiapAvatar(nama: nama, warna: SiapWarna.biru, latar: SiapWarna.biruMuda, ukuran: 46),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(siapNamaRapi(nama),
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks)),
                                  const SizedBox(height: 2),
                                  Text(nis.isEmpty ? 'NIS -' : 'NIS $nis',
                                      style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: SiapWarna.indigoMuda,
                                foregroundColor: SiapWarna.indigo,
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              onPressed: bukaRekap,
                              icon: const Icon(Icons.print_outlined, size: 20),
                              label: const Text('Rekap'),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}
