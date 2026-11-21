import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/siap_ui.dart';
import '../models/academic_models.dart';
import 'class_detail_view.dart';

/// Teks pendek untuk lencana kelas ("Kelas 4A" -> "4A").
String lencanaKelas(String nama) {
  final pendek = nama.replaceFirst(RegExp(r'^\s*kelas\s*', caseSensitive: false), '').trim();
  final teks = pendek.isEmpty ? nama.trim() : pendek;
  return teks.length <= 3 ? teks : teks.substring(0, 3);
}

class ClassManagementView extends ConsumerStatefulWidget {
  const ClassManagementView({super.key});

  @override
  ConsumerState<ClassManagementView> createState() => _ClassManagementViewState();
}

class _ClassManagementViewState extends ConsumerState<ClassManagementView> {

  // ==========================================================
  // FUNGSI 1: TAMBAH KELAS
  // ==========================================================
  void _showAddClassDialog(BuildContext context) {
    final nameController = TextEditingController();
    final levelController = TextEditingController();
    String? selectedSemesterId;
    String? selectedWaliKelasId;
    String? selectedWaliKelasName;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              title: siapJudulDialog('Tambah Ruang Kelas'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: siapInput(label: 'Nama Kelas (Contoh: IPA 1)', ikon: Icons.meeting_room_outlined),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: levelController,
                      decoration: siapInput(label: 'Tingkat (Contoh: 10)', ikon: Icons.layers_outlined),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),

                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('semesters').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final semesters = snapshot.data!.docs;
                        return DropdownButtonFormField<String>(
                          decoration: siapInput(label: 'Pilih Semester', ikon: Icons.calendar_month_outlined),
                          isExpanded: true,
                          value: selectedSemesterId,
                          items: semesters.map((s) => DropdownMenuItem(value: s.id, child: Text(s['name']))).toList(),
                          onChanged: (val) => setState(() => selectedSemesterId = val),
                        );
                      }
                    ),
                    const SizedBox(height: 12),

                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'guru').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final gurus = snapshot.data!.docs;
                        return DropdownButtonFormField<String>(
                          decoration: siapInput(label: 'Pilih Wali Kelas (Opsional)', ikon: Icons.person_outline),
                          isExpanded: true,
                          value: selectedWaliKelasId,
                          items: gurus.map((g) {
                            final data = g.data() as Map<String, dynamic>;
                            return DropdownMenuItem(value: g.id, child: Text(data['name'] ?? 'Guru Tanpa Nama'));
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedWaliKelasId = val;
                              selectedWaliKelasName = (gurus.firstWhere((g) => g.id == val).data() as Map<String, dynamic>)['name'];
                            });
                          },
                        );
                      }
                    ),
                  ],
                ),
              ),
              actions: [
                siapTombolBatal(context),
                ElevatedButton(
                  style: siapTombol(SiapWarna.indigo, tinggi: 48),
                  onPressed: () {
                    if (nameController.text.isNotEmpty && selectedSemesterId != null) {
                      final docRef = FirebaseFirestore.instance.collection('classes').doc();
                      docRef.set({
                        'id': docRef.id,
                        'name': nameController.text.trim(),
                        'level': levelController.text.trim(),
                        'semesterId': selectedSemesterId,
                        'homeroomTeacherId': selectedWaliKelasId,
                        'homeroomTeacherName': selectedWaliKelasName,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kelas berhasil ditambahkan!'), backgroundColor: Colors.green));
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama Kelas dan Semester wajib diisi!'), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text('Simpan'),
                )
              ]
            );
          }
        );
      }
    );
  }

  // ==========================================================
  // FUNGSI 2: EDIT KELAS (GANTI WALI KELAS) -> SOLUSI GURU DEWI
  // ==========================================================
  void _showEditClassDialog(BuildContext context, String classId, Map<String, dynamic> currentData) {
    final nameController = TextEditingController(text: currentData['name']);
    final levelController = TextEditingController(text: currentData['level']?.toString() ?? '');
    String? selectedSemesterId = currentData['semesterId'];
    String? selectedWaliKelasId = currentData['homeroomTeacherId'];
    String? selectedWaliKelasName = currentData['homeroomTeacherName'];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              title: siapJudulDialog('Edit Kelas & Wali Kelas'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: nameController, decoration: siapInput(label: 'Nama Kelas', ikon: Icons.meeting_room_outlined)),
                    const SizedBox(height: 12),
                    TextField(controller: levelController, decoration: siapInput(label: 'Tingkat', ikon: Icons.layers_outlined), keyboardType: TextInputType.number),
                    const SizedBox(height: 12),

                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('semesters').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final semesters = snapshot.data!.docs;

                        // Cek apakah semester lama masih ada di database
                        bool semesterExists = semesters.any((s) => s.id == selectedSemesterId);
                        if (!semesterExists) selectedSemesterId = null;

                        return DropdownButtonFormField<String>(
                          decoration: siapInput(label: 'Pilih Semester', ikon: Icons.calendar_month_outlined),
                          isExpanded: true,
                          value: selectedSemesterId,
                          items: semesters.map((s) => DropdownMenuItem(value: s.id, child: Text(s['name']))).toList(),
                          onChanged: (val) => setState(() => selectedSemesterId = val),
                        );
                      }
                    ),
                    const SizedBox(height: 12),

                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'guru').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final gurus = snapshot.data!.docs;

                        // KECERDASAN ANTI-CRASH: Cek apakah guru lama (ex: Dewi) sudah dihapus?
                        bool teacherExists = gurus.any((g) => g.id == selectedWaliKelasId);
                        if (!teacherExists && selectedWaliKelasId != null) {
                          selectedWaliKelasId = null; // Reset ke null agar dropdown tidak crash
                          selectedWaliKelasName = null;
                        }

                        return DropdownButtonFormField<String>(
                          decoration: siapInput(label: 'Ganti Wali Kelas (Opsional)', ikon: Icons.person_outline),
                          isExpanded: true,
                          value: selectedWaliKelasId,
                          items: gurus.map((g) {
                            final data = g.data() as Map<String, dynamic>;
                            return DropdownMenuItem(value: g.id, child: Text(data['name'] ?? 'Guru Tanpa Nama'));
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedWaliKelasId = val;
                              selectedWaliKelasName = (gurus.firstWhere((g) => g.id == val).data() as Map<String, dynamic>)['name'];
                            });
                          },
                        );
                      }
                    ),
                  ],
                ),
              ),
              actions: [
                siapTombolBatal(context),
                ElevatedButton(
                  style: siapTombol(SiapWarna.indigo, tinggi: 48),
                  onPressed: () async {
                    if (nameController.text.isNotEmpty && selectedSemesterId != null) {
                      await FirebaseFirestore.instance.collection('classes').doc(classId).update({
                        'name': nameController.text.trim(),
                        'level': levelController.text.trim(),
                        'semesterId': selectedSemesterId,
                        'homeroomTeacherId': selectedWaliKelasId, // Update Guru Baru
                        'homeroomTeacherName': selectedWaliKelasName,
                      });
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perubahan kelas berhasil disimpan!'), backgroundColor: Colors.green));
                      }
                    }
                  },
                  child: const Text('Simpan Perubahan'),
                )
              ]
            );
          }
        );
      }
    );
  }

  Future<void> _hapusKelas(BuildContext context, String classId, String className) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.delete_outline,
      warna: SiapWarna.merah,
      judul: 'Hapus Kelas?',
      isi: 'Yakin ingin menghapus kelas "$className"? Semua data jadwal di dalamnya bisa rusak.',
      labelOk: 'Hapus Permanen',
    );
    if (!ok) return;
    FirebaseFirestore.instance.collection('classes').doc(classId).delete();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kelas berhasil dihapus.'), backgroundColor: Colors.green));
    }
  }

  Widget _baris(IconData ikon, String teks, {Color warna = SiapWarna.teksAbu}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(ikon, size: 18, color: warna)),
          const SizedBox(width: 6),
          Expanded(child: Text(teks, style: TextStyle(fontSize: 15, color: warna == SiapWarna.teksAbu ? SiapWarna.teks : warna))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiapWarna.latar,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SiapWarna.indigo,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onPressed: () => _showAddClassDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kelas', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('classes').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const SiapKosong(
              ikon: Icons.meeting_room_outlined,
              judul: 'Belum ada data kelas.',
              keterangan: 'Tekan tombol Tambah Kelas untuk membuat ruang kelas.',
            );
          }

          final classes = snapshot.data!.docs;

          return ListView.builder(
            itemCount: classes.length,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
            itemBuilder: (context, index) {
              final doc = classes[index];
              final data = doc.data() as Map<String, dynamic>;

              final classId = doc.id;
              final className = data['name'] ?? 'Tanpa Nama';
              final level = data['level'] ?? '-';
              final semesterId = (data['semesterId'] ?? '').toString().trim();
              final waliKelasName = data['homeroomTeacherName'] ?? 'Belum Ditugaskan / Kosong'; // Peringatan jika kosong

              return SiapKartu(
                onTap: () {
                  final classModelDummy = ClassModel(
                    id: classId,
                    name: className,
                    level: level.toString(),
                    semesterId: semesterId,
                  );

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ClassDetailView(classData: classModelDummy),
                    ),
                  );
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: SiapWarna.indigoMuda, borderRadius: BorderRadius.circular(16)),
                      child: Text(lencanaKelas(className),
                          style: const TextStyle(color: SiapWarna.indigo, fontWeight: FontWeight.w800, fontSize: 20)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(className, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: SiapWarna.teks)),
                          _baris(Icons.layers_outlined, 'Tingkat $level'),
                          _baris(Icons.person_outline, 'Wali Kelas: $waliKelasName'),
                          const SizedBox(height: 8),
                          if (semesterId.isEmpty)
                            const SizedBox.shrink()
                          else
                            FutureBuilder<DocumentSnapshot>(
                              future: FirebaseFirestore.instance.collection('semesters').doc(semesterId).get(),
                              builder: (context, semSnapshot) {
                                if (semSnapshot.connectionState == ConnectionState.waiting) {
                                  return const SiapPil(teks: 'Memuat semester...', warna: SiapWarna.teksAbu, latar: SiapWarna.abuMuda);
                                }
                                if (!semSnapshot.hasData || !semSnapshot.data!.exists) {
                                  return const SiapPil(teks: 'Semester Dihapus', ikon: Icons.error_outline, warna: SiapWarna.merah, latar: SiapWarna.merahMuda);
                                }

                                final semData = semSnapshot.data!.data() as Map<String, dynamic>;
                                final semName = semData['name'] ?? 'Unknown';

                                return SiapPil(
                                  teks: 'Semester $semName',
                                  ikon: Icons.calendar_today_outlined,
                                  warna: SiapWarna.indigo,
                                  latar: SiapWarna.indigoMuda,
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      children: [
                        // TOMBOL EDIT KELAS
                        SiapTombolIkon(
                          ikon: Icons.edit_outlined,
                          warna: SiapWarna.indigo,
                          latar: SiapWarna.indigoMuda,
                          tooltip: 'Edit Kelas & Ganti Wali',
                          onPressed: () => _showEditClassDialog(context, classId, data),
                        ),
                        const SizedBox(height: 20),
                        SiapTombolIkon(
                          ikon: Icons.delete_outline,
                          latar: SiapWarna.merahMuda,
                          tooltip: 'Hapus Kelas',
                          onPressed: () => _hapusKelas(context, classId, className),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
