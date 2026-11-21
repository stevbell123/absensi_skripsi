import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart'; // TAMBAHAN: Package untuk import file JSON
import 'package:intl/intl.dart';

// PENTING: Sesuaikan path import ini dengan lokasi file riwayat_backup_page.dart Anda
import 'riwayat_backup_page.dart';
import '../../research/presentation/research_settings_sheet.dart';
import '../../../core/backup/backup_service.dart';
import '../../../core/theme/siap_ui.dart';

class BerandaAdminView extends StatefulWidget {
  const BerandaAdminView({super.key});

  @override
  State<BerandaAdminView> createState() => _BerandaAdminViewState();
}

class _BerandaAdminViewState extends State<BerandaAdminView> {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;
  
  String _getTodayString() {
    int weekday = DateTime.now().weekday;
    switch (weekday) {
      case 1: return 'Senin'; case 2: return 'Selasa'; case 3: return 'Rabu';
      case 4: return 'Kamis'; case 5: return 'Jumat'; case 6: return 'Sabtu';
      case 7: return 'Minggu'; default: return 'Senin';
    }
  }

  // =====================================================================
  // 1. FITUR PROFIL & LOGOUT
  // =====================================================================
  void _showProfileMenu(String nama, String email, String role) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.indigo.shade100,
                child: Text(nama.isNotEmpty ? nama[0].toUpperCase() : '?', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.indigo)),
              ),
              const SizedBox(height: 16),
              Text(nama, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(email, style: TextStyle(color: Colors.grey.shade600)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(12)),
                child: Text(role.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
              ),
              const Divider(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade50,
                    foregroundColor: Colors.red,
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar (Log Out)', style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () async {
                    Navigator.pop(context); 
                    await FirebaseAuth.instance.signOut(); 
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  // =====================================================================
  // 2. FITUR BACKUP KE FIRESTORE (KHUSUS DEVELOPER)
  // =====================================================================
  // Backup disimpan di koleksi 'backups' (lihat BackupService) dan bisa dilihat
  // di halaman Riwayat Backup maupun di Firebase Console.
  Future<void> _backupKeFirestore() async {
    showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));

    try {
      final pembuat = FirebaseAuth.instance.currentUser?.email ?? 'developer';
      final total = await BackupService().buatBackup(dibuatOleh: pembuat);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('✅ Backup tersimpan di Firestore ($total dokumen). Lihat di Riwayat Backup.'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal Backup: $e'), backgroundColor: Colors.red));
      }
    }
  }

  // =====================================================================
  // 3. FITUR WIPE DATA (RESET OPERASIONAL HARIAN)
  // =====================================================================
  Future<void> _wipeDataDaily() async {
    showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
    try {
      final db = FirebaseFirestore.instance;
      final schedules = await db.collection('schedules').where('isAbsent', isEqualTo: true).get();
      
      WriteBatch batch = db.batch();
      for (var doc in schedules.docs) {
        batch.update(doc.reference, {
          'isAbsent': false,
          'substituteTeacherId': null,
          'substituteTeacherName': null,
        });
      }
      await batch.commit();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seluruh jadwal guru berhasil di-reset ke normal!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal reset: $e'), backgroundColor: Colors.red));
      }
    }
  }

  // =====================================================================
  // 4. FITUR IMPORT (RESTORE DATABASE) - FITUR BARU
  // =====================================================================
  Future<void> _importDatabaseFromJson() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        // Tampilkan loading screen
        showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));

        File file = File(result.files.single.path!);
        String jsonString = await file.readAsString();

        // Mendukung berkas backup format baru (tipe data utuh) maupun format lama
        final jumlah = await BackupService().pulihkanDariJson(jsonString);

        if (mounted) {
          Navigator.pop(context); // Tutup loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('✅ Data berhasil dipulihkan ($jumlah dokumen)!'), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Tutup loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Gagal Restore: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _showSubstituteDialog(String scheduleId, String originalTeacherId, String originalTeacherName) async {
    String? selectedSubstituteId;
    String? selectedSubstituteName;
    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              title: siapJudulDialog('Tunjuk Guru Pengganti'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: SiapWarna.abuMuda, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline, color: SiapWarna.teksAbu, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Guru Asli: $originalTeacherName',
                              style: const TextStyle(color: SiapWarna.teksAbu, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Pilih guru yang sedang kosong/tersedia:',
                      style: TextStyle(fontWeight: FontWeight.w700, color: SiapWarna.teks)),
                  const SizedBox(height: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'guru').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const CircularProgressIndicator();
                      final availableTeachers = snapshot.data!.docs.where((doc) => doc.id != originalTeacherId).toList();
                      return DropdownButtonFormField<String>(
                        decoration: siapInput(hint: 'Pilih guru'),
                        isExpanded: true,
                        value: selectedSubstituteId,
                        items: availableTeachers.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return DropdownMenuItem(value: doc.id, child: Text(data['name'] ?? 'Tanpa Nama'));
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            selectedSubstituteId = val;
                            selectedSubstituteName = (availableTeachers.firstWhere((d) => d.id == val).data() as Map<String, dynamic>)['name'];
                          });
                        },
                      );
                    },
                  ),
                ],
              ),
              actions: [
                siapTombolBatal(context),
                ElevatedButton(
                  style: siapTombol(SiapWarna.oranye, tinggi: 48),
                  onPressed: () async {
                    if (selectedSubstituteId != null) {
                      await FirebaseFirestore.instance.collection('schedules').doc(scheduleId).update({'isAbsent': true, 'substituteTeacherId': selectedSubstituteId, 'substituteTeacherName': selectedSubstituteName});
                      if (context.mounted) { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengganti ditugaskan!'), backgroundColor: Colors.green)); }
                    }
                  },
                  child: const Text('Tugaskan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _markAsAbsent(String scheduleId) async {
    await FirebaseFirestore.instance.collection('schedules').doc(scheduleId).update({'isAbsent': true, 'substituteTeacherId': null, 'substituteTeacherName': null});
  }

  Future<void> _resetSchedule(String scheduleId) async {
    await FirebaseFirestore.instance.collection('schedules').doc(scheduleId).update({'isAbsent': false, 'substituteTeacherId': null, 'substituteTeacherName': null});
  }

  String _sapaan() {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi,';
    if (jam < 15) return 'Selamat siang,';
    if (jam < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  /// Header indigo (menyatu dengan app bar) + 3 kartu ringkasan yang menumpang di bawahnya.
  Widget _header(String userName, String userEmail, String rawRole, int jumlahJadwal) {
    final tanggal = DateFormat('EEEE, d MMMM y', 'id_ID').format(DateTime.now());
    return Stack(
      children: [
        Container(
          height: 150,
          decoration: const BoxDecoration(
            color: SiapWarna.indigo,
            borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_sapaan(), style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, color: Colors.white70, size: 16),
                            const SizedBox(width: 6),
                            Text(tanggal, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showProfileMenu(userName, userEmail, rawRole),
                    child: Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white38, width: 4),
                      ),
                      child: Text(
                        siapInisial(userName),
                        style: const TextStyle(color: SiapWarna.indigo, fontSize: 24, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _RingkasanBeranda(jumlahJadwal: jumlahJadwal),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kartuJadwal(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final scheduleId = doc.id;
    final className = data['className'] ?? 'Kelas';
    final subjectName = data['subjectName'] ?? 'Mapel';
    final teacherName = data['teacherName'] ?? 'Guru';
    final teacherId = data['teacherId'] ?? '';
    final jamMulai = siapJam(data['startTime']);
    final jamSelesai = siapJam(data['endTime']);

    final isAbsent = data['isAbsent'] ?? false;
    final substituteName = data['substituteTeacherName'];

    Color statusColor = SiapWarna.hijau;
    Color statusLatar = SiapWarna.hijauMuda;
    String statusText = 'Normal';
    IconData statusIcon = Icons.check_circle_outline;

    if (isAbsent && substituteName == null) {
      statusColor = SiapWarna.merah;
      statusLatar = SiapWarna.merahMuda;
      statusText = 'Guru Kosong (Butuh Pengganti)';
      statusIcon = Icons.error_outline;
    } else if (isAbsent && substituteName != null) {
      statusColor = SiapWarna.oranye;
      statusLatar = SiapWarna.oranyeMuda;
      statusText = 'Digantikan oleh $substituteName';
      statusIcon = Icons.swap_horiz;
    }

    return SiapKartu(
      garisTepi: (isAbsent && substituteName == null) ? const Color(0xFFF5C2C2) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (jamMulai.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(Icons.schedule, color: SiapWarna.indigo, size: 18),
                  const SizedBox(width: 6),
                  Text(jamSelesai.isEmpty ? jamMulai : '$jamMulai – $jamSelesai',
                      style: const TextStyle(color: SiapWarna.indigo, fontWeight: FontWeight.w700, fontSize: 15)),
                ],
              ),
            ),
          Text('$className – ${siapNamaMapel(subjectName.toString())}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: SiapWarna.teks)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.person_outline, color: SiapWarna.teksAbu, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Guru Utama: $teacherName', style: const TextStyle(fontSize: 15, color: SiapWarna.teks)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SiapPil(teks: statusText, warna: statusColor, latar: statusLatar, ikon: statusIcon, ukuranHuruf: 14),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: SiapWarna.garis),
          ),
          if (!isAbsent)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: siapTombolGaris(SiapWarna.merah, tinggi: 48),
                onPressed: () => _markAsAbsent(scheduleId),
                icon: const Icon(Icons.person_off_outlined),
                label: const Text('Tandai Kosong'),
              ),
            )
          else if (isAbsent && substituteName == null)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: siapTombol(SiapWarna.oranye, tinggi: 48),
                    onPressed: () => _showSubstituteDialog(scheduleId, teacherId, teacherName),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: const Text('Tunjuk Pengganti'),
                  ),
                ),
                const SizedBox(width: 8),
                siapTombolBatal(context, label: 'Batalkan', onPressed: () => _resetSchedule(scheduleId)),
              ],
            )
          else
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: SiapWarna.indigo,
                minimumSize: const Size(0, 44),
                textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
              ),
              onPressed: () => _resetSchedule(scheduleId),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Kembalikan ke Normal'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _getTodayString();

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      body: currentUserId == null
      ? const Center(child: CircularProgressIndicator())
      : StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
        builder: (context, userSnapshot) {

          String userName = 'Memuat...';
          String userEmail = '';
          String rawRole = 'admin';

          if (userSnapshot.hasData && userSnapshot.data!.exists) {
            final data = userSnapshot.data!.data() as Map<String, dynamic>;
            userName = data['name'] ?? 'Admin';
            userEmail = data['email'] ?? '';
            rawRole = data['role'] ?? 'admin';
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('schedules').where('day', isEqualTo: today).snapshots(),
            builder: (context, snapshot) {
              final memuat = snapshot.connectionState == ConnectionState.waiting;
              // Urutkan menurut jam mulai (hanya urutan tampilan)
              final schedules = [...?snapshot.data?.docs]
                ..sort((a, b) => siapJam((a.data() as Map<String, dynamic>)['startTime'])
                    .compareTo(siapJam((b.data() as Map<String, dynamic>)['startTime'])));

              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _header(userName, userEmail, rawRole, schedules.length),

                  // ==========================================================
                  // PANEL DEVELOPER
                  // ==========================================================
              if (rawRole == 'developer')
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.amber, width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.amber.withOpacity(0.2), blurRadius: 8, spreadRadius: 1)]
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.terminal, color: Colors.amber),
                          SizedBox(width: 8),
                          Text('DEVELOPER CONTROL PANEL', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text('Status: SuperUser (God Mode)\nDatabase: Realtime Sync Active', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5)),
                      const SizedBox(height: 16),
                      // TOMBOL 0: MODE PENELITIAN (UNGU) - hanya akun developer (tim peneliti).
                      // Pengaturan tersimpan per perangkat, jadi tetap berlaku saat guru login di HP yang sama.
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          icon: const Icon(Icons.science),
                          label: const Text('MODE PENELITIAN (Skripsi)', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () => tampilkanPengaturanPenelitian(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // TOMBOL 1: BACKUP DATABASE (KUNING)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          icon: const Icon(Icons.cloud_upload),
                          label: const Text('BACKUP KE FIRESTORE', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: _backupKeFirestore,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // TOMBOL 2: RIWAYAT BACKUP OTOMATIS (BIRU)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade800,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          icon: const Icon(Icons.history),
                          label: const Text('Lihat Riwayat Backup', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const RiwayatBackupPage()),
                            );
                          }, 
                        ),
                      ),
                      const SizedBox(height: 8),
                      // TOMBOL 3: WIPE DATA (MERAH)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade900,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          icon: const Icon(Icons.delete_forever),
                          label: const Text('WIPE DATA: Reset Jadwal', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: _wipeDataDaily, 
                        ),
                      ),
                      const SizedBox(height: 8),
                      // TOMBOL 4: IMPORT DATA RESTORE (HIJAU) - TAMBAHAN BARU
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          icon: const Icon(Icons.upload_file),
                          label: const Text('IMPORT DATA: Restore JSON', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: _importDatabaseFromJson, 
                        ),
                      ),
                    ],
                  ),
                ),
                  // ==========================================================

                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
                    child: SiapJudulBagian('Pantauan Jadwal Kelas'),
                  ),

                  if (memuat)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (schedules.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SiapKartu(
                        padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
                        child: Column(
                          children: [
                            const SiapIkonKotak(ikon: Icons.event_outlined, ukuran: 72, bulat: true),
                            const SizedBox(height: 16),
                            Text('Belum ada jadwal kelas hari $today',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
                            const SizedBox(height: 6),
                            const Text('Jadwal yang dibuat akan tampil di sini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                          ],
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(children: schedules.map(_kartuJadwal).toList()),
                    ),
                ],
              );
            },
          );
        }
      ),
    );
  }
}

/// Tiga kartu ringkasan Beranda: Kelas Aktif, Jadwal Hari Ini, Semester.
/// Hanya membaca data (semester berstatus Aktif dan kelas di semester itu).
class _RingkasanBeranda extends StatelessWidget {
  const _RingkasanBeranda({required this.jumlahJadwal});

  final int jumlahJadwal;

  Widget _kartu(IconData ikon, Color warna, Color latar, String nilai, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: siapBayangan,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SiapIkonKotak(ikon: ikon, warna: warna, latar: latar, ukuran: 36),
            const SizedBox(height: 10),
            Text(nilai,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 2,
                style: const TextStyle(fontSize: 13, color: SiapWarna.teksAbu, height: 1.25)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('semesters').where('status', isEqualTo: 'Aktif').limit(1).snapshots(),
      builder: (context, semSnap) {
        final semDocs = semSnap.data?.docs ?? [];
        final semesterId = semDocs.isEmpty ? null : semDocs.first.id;
        final namaSemester = semDocs.isEmpty
            ? '-'
            : ((semDocs.first.data() as Map<String, dynamic>)['name'] ?? '-').toString();

        return StreamBuilder<QuerySnapshot>(
          stream: semesterId == null
              ? const Stream<QuerySnapshot>.empty()
              : FirebaseFirestore.instance.collection('classes').where('semesterId', isEqualTo: semesterId).snapshots(),
          builder: (context, kelasSnap) {
            final jumlahKelas = semesterId == null ? '0' : (kelasSnap.hasData ? '${kelasSnap.data!.docs.length}' : '…');
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _kartu(Icons.groups_outlined, SiapWarna.indigo, SiapWarna.indigoMuda, jumlahKelas, 'Kelas Aktif'),
                  const SizedBox(width: 10),
                  _kartu(Icons.schedule, const Color(0xFF00897B), const Color(0xFFE0F2F1), '$jumlahJadwal', 'Jadwal Hari Ini'),
                  const SizedBox(width: 10),
                  _kartu(Icons.calendar_month_outlined, const Color(0xFF7E57C2), const Color(0xFFEDE7F6), namaSemester, 'Semester'),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
