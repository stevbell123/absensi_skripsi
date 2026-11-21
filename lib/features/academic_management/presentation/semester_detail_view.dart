import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/siap_ui.dart';
import '../../../core/utils/nis_siswa.dart';
import 'class_management_view.dart' show lencanaKelas;
import 'student_performance_view.dart';

// ============================================================================
// HALAMAN 1: MENAMPILKAN DAFTAR KELAS
// ============================================================================
class SemesterDetailView extends StatelessWidget {
  final String semesterId;
  final String semesterName;

  const SemesterDetailView({super.key, required this.semesterId, required this.semesterName});

  Widget _baris(IconData ikon, String teks) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(ikon, size: 18, color: SiapWarna.teksAbu),
          const SizedBox(width: 6),
          Expanded(child: Text(teks, style: const TextStyle(fontSize: 15, color: SiapWarna.teksAbu))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiapWarna.latar,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        // Subjudul status semester (hanya dibaca)
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('semesters').doc(semesterId).snapshots(),
          builder: (context, snap) {
            final data = snap.data?.data() as Map<String, dynamic>?;
            final status = data?['status'];
            return siapAppBar(
              'Semester $semesterName',
              subjudul: status == null ? null : (status == 'Aktif' ? 'Semester sedang aktif' : 'Semester arsip'),
            );
          },
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('classes')
            .where('semesterId', isEqualTo: semesterId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const SiapKosong(ikon: Icons.meeting_room_outlined, judul: 'Belum ada kelas di semester ini.');
          }

          final classes = snapshot.data!.docs;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text('${classes.length} kelas di semester ini',
                  style: const TextStyle(fontSize: 15, color: SiapWarna.teksAbu, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              ...classes.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final className = data['name'] ?? 'Tanpa Nama';
                final level = data['level'] ?? '-';
                final wali = data['homeroomTeacherName'] ?? 'Belum ditugaskan';

                return SiapKartu(
                  onTap: () {
                    // Navigasi memanggil Widget halaman kedua yang ada di bawah file ini
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => _SemesterStudentListView(
                          classId: doc.id,
                          className: className,
                          semesterId: semesterId,
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: SiapWarna.indigo, borderRadius: BorderRadius.circular(16)),
                        child: Text(lencanaKelas(className),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(className, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: SiapWarna.teks)),
                            _baris(Icons.layers_outlined, 'Tingkat $level'),
                            _baris(Icons.person_outline, 'Wali Kelas: $wali'),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: SiapWarna.teksAbu),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================================
// HALAMAN 2: MENAMPILKAN DAFTAR SISWA (Masih di dalam 1 file yang sama)
// ============================================================================
class _SemesterStudentListView extends StatefulWidget {
  final String classId;
  final String className;
  final String semesterId;

  const _SemesterStudentListView({
    required this.classId,
    required this.className,
    required this.semesterId,
  });

  @override
  State<_SemesterStudentListView> createState() => _SemesterStudentListViewState();
}

class _SemesterStudentListViewState extends State<_SemesterStudentListView> {
  /// Kata pencarian nama (hanya menyaring tampilan).
  String _cari = '';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .doc(widget.classId)
          .collection('students')
          .orderBy('name')
          .snapshots(),
      builder: (context, snapshot) {
        final semua = snapshot.data?.docs ?? [];
        Widget isi;

        if (snapshot.connectionState == ConnectionState.waiting) {
          isi = const Center(child: CircularProgressIndicator());
        } else if (semua.isEmpty) {
          isi = const SiapKosong(ikon: Icons.groups_outlined, judul: 'Belum ada data siswa di kelas ini.');
        } else {
          final kunci = _cari.trim().toLowerCase();
          final students = kunci.isEmpty
              ? semua
              : semua.where((d) => ((d.data() as Map<String, dynamic>)['name'] ?? '').toString().toLowerCase().contains(kunci)).toList();

          isi = ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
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
                student['className'] = widget.className;
                student['classId'] = widget.classId;

                final nama = (student['name'] ?? '').toString();
                final nis = nisDariDataSiswa(student);

                void bukaRekap() {
                  // Navigasi ke halaman Rapor Mini
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StudentPerformanceView(
                        studentData: student,
                        semesterId: widget.semesterId,
                      ),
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
                        icon: const Icon(Icons.bar_chart_rounded, size: 20),
                        label: const Text('Rekap'),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        }

        return Scaffold(
          backgroundColor: SiapWarna.latar,
          appBar: siapAppBar(
            'Siswa ${widget.className}',
            subjudul: semua.isEmpty ? null : '${semua.length} siswa',
          ),
          body: isi,
        );
      },
    );
  }
}
