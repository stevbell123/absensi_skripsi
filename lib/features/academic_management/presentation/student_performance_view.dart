import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/siap_ui.dart';
import '../../../core/utils/nis_siswa.dart';
import '../../attendance/widgets/pdf_khs_service.dart'; // Pastikan path ini benar

class StudentPerformanceView extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final String semesterId;

  const StudentPerformanceView({super.key, required this.studentData, required this.semesterId});

  @override
  Widget build(BuildContext context) {
    final studentName = studentData['name'] ?? 'Siswa';
    final className = studentData['className'] ?? '';
    final studentId = studentData['studentId'] ?? '';
    final classId = studentData['classId'] ?? '';
    final nis = nisDariDataSiswa(studentData);

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      appBar: siapAppBar(
        siapNamaRapi(studentName.toString()),
        subjudul: nis.isEmpty ? className : '$className · NIS $nis',
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('attendance')
            .where('classId', isEqualTo: classId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 1. Menghitung Absensi dari Database
          Map<String, Map<String, int>> subjectAttendance = {};
          if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
            for (var doc in snapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              final subjectName = data['subjectName'] ?? 'Umum';
              final records = data['records'] as List<dynamic>? ?? [];

              for (var record in records) {
                if (record['studentId'] == studentId) {
                  final status = record['status'].toString().toLowerCase();
                  if (!subjectAttendance.containsKey(subjectName)) {
                    subjectAttendance[subjectName] = {'hadir': 0, 'izin': 0, 'sakit': 0, 'alpa': 0};
                  }

                  if (status == 'hadir') {
                    subjectAttendance[subjectName]!['hadir'] = subjectAttendance[subjectName]!['hadir']! + 1;
                  } else if (status == 'izin') {
                    subjectAttendance[subjectName]!['izin'] = subjectAttendance[subjectName]!['izin']! + 1;
                  } else if (status == 'sakit') {
                    subjectAttendance[subjectName]!['sakit'] = subjectAttendance[subjectName]!['sakit']! + 1;
                  } else if (status == 'alpa') {
                    subjectAttendance[subjectName]!['alpa'] = subjectAttendance[subjectName]!['alpa']! + 1;
                  }
                }
              }
            }
          }

          if (subjectAttendance.isEmpty) {
            return const SiapKosong(
              ikon: Icons.history_toggle_off,
              judul: 'Belum ada riwayat absensi.',
              keterangan: 'Rekap muncul setelah guru menyimpan absensi kelas.',
            );
          }

          // Total kehadiran dari semua mapel (hanya untuk tampilan)
          int totalHadir = 0;
          int totalPertemuan = 0;
          for (final stats in subjectAttendance.values) {
            totalHadir += stats['hadir']!;
            totalPertemuan += stats['hadir']! + stats['izin']! + stats['sakit']! + stats['alpa']!;
          }
          final persen = totalPertemuan == 0 ? 0.0 : totalHadir / totalPertemuan;

          // 2. Tampilan Layar (Ringkasan + Daftar Absensi + Tombol Cetak)
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  children: [
                    SiapKartu(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Kehadiran',
                              style: TextStyle(fontSize: 15, color: SiapWarna.teksAbu, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                text: '$totalHadir',
                                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: SiapWarna.hijau),
                              ),
                              TextSpan(
                                text: '  dari $totalPertemuan pertemuan',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: SiapWarna.teks),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: persen,
                                    minHeight: 10,
                                    color: SiapWarna.hijau,
                                    backgroundColor: SiapWarna.hijauMuda,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text('${(persen * 100).round()}%',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.hijau)),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // --- DAFTAR KARTU ABSENSI PER MAPEL ---
                    ...subjectAttendance.entries.map((entry) {
                      final subject = entry.key;
                      final stats = entry.value;

                      return SiapKartu(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              siapNamaMapel(subject.toString()),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SiapWarna.indigo),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(height: 1, color: SiapWarna.garis),
                            ),
                            Row(
                              children: [
                                _buildMiniStat('Hadir', stats['hadir']!, SiapWarna.hijau, SiapWarna.hijauMuda),
                                const SizedBox(width: 8),
                                _buildMiniStat('Izin', stats['izin']!, SiapWarna.biru, SiapWarna.biruMuda),
                                const SizedBox(width: 8),
                                _buildMiniStat('Sakit', stats['sakit']!, SiapWarna.kuning, SiapWarna.kuningMuda),
                                const SizedBox(width: 8),
                                _buildMiniStat('Alpa', stats['alpa']!, SiapWarna.merah, SiapWarna.merahMuda),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // --- TOMBOL CETAK PDF ---
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: siapTombol(SiapWarna.indigo, tinggi: 54),
                      onPressed: () {
                        try {
                          // Panggil fungsi cetak PDF, bagian nilai dikosongkan (Map kosong {})
                          PdfKhsService.printKHS(
                            studentName: studentName,
                            className: className,
                            semesterName: semesterId,
                            attendanceData: subjectAttendance,
                            gradesData: {}, // <--- RAHASIANYA DI SINI, DATA NILAI DIKOSONGKAN
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Gagal mencetak PDF: $e'), backgroundColor: Colors.red)
                          );
                        }
                      },
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Cetak Laporan Absensi (PDF)'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Kotak angka per status (Hadir/Izin/Sakit/Alpa)
  Widget _buildMiniStat(String title, int count, Color color, Color latar) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: color)
            ),
          ],
        ),
      ),
    );
  }
}
