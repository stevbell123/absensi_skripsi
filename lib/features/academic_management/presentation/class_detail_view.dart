import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/siap_ui.dart';
// Import Provider CSV-mu di sini
import 'import_csv_provider.dart';
// Import layar registrasi wajah AI
import 'RegisterStudentScreen.dart';
import '../../../core/utils/nis_siswa.dart';

/// Urutan hari untuk mengelompokkan jadwal (hanya tampilan).
const _urutanHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

class ClassDetailView extends ConsumerStatefulWidget {
  final dynamic classData;

  const ClassDetailView({super.key, required this.classData});

  @override
  ConsumerState<ClassDetailView> createState() => _ClassDetailViewState();
}

class _ClassDetailViewState extends ConsumerState<ClassDetailView> {

  // ===================================================================
  // STATUS WAJAH (HANYA BACA)
  // -------------------------------------------------------------------
  // Membaca koleksi templat wajah di Firestore untuk menandai siswa yang
  // sudah registrasi. Sengaja TIDAK memakai FaceDatabaseService.syncByClass
  // karena fungsi itu mengosongkan cache wajah Hive di HP (dipakai presensi).
  // Nama koleksi sama dengan FaceDatabaseService._firestoreCollection.
  // ===================================================================
  static const _koleksiWajah = 'face_embeddings';
  Set<String>? _nisTerdaftar; // null = belum diketahui / gagal dibaca
  String _kunciNisTerakhir = '';

  Future<void> _muatStatusWajah(List<String> daftarNis) async {
    final nisValid = daftarNis.where((n) => n.isNotEmpty).toList();
    final hasil = <String>{};
    try {
      for (var i = 0; i < nisValid.length; i += 10) {
        final potong = nisValid.sublist(i, i + 10 > nisValid.length ? nisValid.length : i + 10);
        final snap = await FirebaseFirestore.instance
            .collection(_koleksiWajah)
            .where('nim', whereIn: potong) // sama dengan FaceDatabaseService.syncByClass
            .get();
        hasil.addAll(snap.docs.map((d) => (d.data()['nim'] ?? d.id).toString()));
      }
      if (mounted) setState(() => _nisTerdaftar = hasil);
    } catch (_) {
      // Mis. offline atau izin ditolak: status wajah tidak ditampilkan.
      if (mounted) setState(() => _nisTerdaftar = null);
    }
  }

  void _cekPerluMuatStatus(List<String> daftarNis) {
    final kunci = daftarNis.join('|');
    if (kunci == _kunciNisTerakhir) return;
    _kunciNisTerakhir = kunci;
    WidgetsBinding.instance.addPostFrameCallback((_) => _muatStatusWajah(daftarNis));
  }

  // ===================================================================
  // FUNGSI IMPORT CSV TERBARU (Menggunakan Provider yang Anda miliki)
  // ===================================================================
  Future<void> _handleImportCSV() async {
    final classId = widget.classData.id;
    final className = widget.classData.name;

    // Menampilkan loading indikator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator())
    );

    try {
      final result = await ref.read(importCsvControllerProvider.notifier).importStudentsToClass(classId);

      if (!mounted) return;
      Navigator.pop(context); // Tutup loading dialog

      if (result == null) {
        // Pengguna menekan batal saat memilih berkas
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pemilihan berkas dibatalkan.'), backgroundColor: Colors.orange)
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Berhasil mengimpor ${result.imported} siswa ke kelas $className!'
              '${result.skipped.isEmpty ? '' : ' (${result.skipped.length} baris dilewati)'}'),
          backgroundColor: Colors.green,
        )
      );

      if (result.skipped.isNotEmpty) {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: siapJudulDialog('Baris yang dilewati'),
            content: SingleChildScrollView(child: Text(result.skipped.join('\n'))),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Tutup loading dialog
      final pesan = e is FormatException ? e.message : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengimpor data: $pesan'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 8),
        )
      );
    }
  }

  // ===================================================================
  // TAB 1: DAFTAR SISWA
  // ===================================================================
  Widget _tabSiswa(String classId, String className) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('classes').doc(classId).collection('students').orderBy('name').snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isNotEmpty) {
          _cekPerluMuatStatus(docs.map((d) => nisDariDataSiswa(d.data() as Map<String, dynamic>)).toList());
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            // TOMBOL IMPORT CSV DI BAGIAN ATAS (Lebih mudah diakses)
            OutlinedButton.icon(
              style: siapTombolGaris(SiapWarna.hijau, tinggi: 54).copyWith(
                backgroundColor: const WidgetStatePropertyAll(Colors.white),
              ),
              onPressed: _handleImportCSV,
              icon: const Icon(Icons.upload_file),
              label: const Text('Import Data Siswa (CSV)'),
            ),
            const SizedBox(height: 8),
            const Text('Format: nis, nama (jenis kelamin opsional)',
                style: TextStyle(fontSize: 13, color: SiapWarna.teksAbu)),
            const SizedBox(height: 16),

            if (snapshot.connectionState == ConnectionState.waiting)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else if (docs.isEmpty)
              SiapKosong(
                ikon: Icons.group_off_outlined,
                judul: 'Belum ada siswa di kelas $className',
                keterangan: 'Silakan tekan tombol Import di atas.',
              )
            else ...[
              Text('${docs.length} siswa',
                  style: const TextStyle(fontSize: 15, color: SiapWarna.teksAbu, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              ...docs.map((doc) => _kartuSiswa(doc, classId)),
            ],
          ],
        );
      },
    );
  }

  Widget _kartuSiswa(QueryDocumentSnapshot doc, String classId) {
    final data = doc.data() as Map<String, dynamic>;
    final nama = (data['name'] ?? '').toString();
    final nis = nisDariDataSiswa(data);
    final bool? terdaftar = (_nisTerdaftar == null || nis.isEmpty) ? null : _nisTerdaftar!.contains(nis);

    return SiapKartu(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar inisial nama (foto wajah tidak disimpan)
              SiapAvatar(nama: nama, ukuran: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(siapNamaRapi(nama),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: SiapWarna.teks)),
                    const SizedBox(height: 2),
                    Text(nis.isEmpty ? 'NIS -' : 'NIS $nis',
                        style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                  ],
                ),
              ),
              // TOMBOL HAPUS
              SiapTombolIkon(
                ikon: Icons.delete_outline,
                tooltip: 'Hapus Siswa',
                onPressed: () => FirebaseFirestore.instance.collection('classes').doc(classId).collection('students').doc(doc.id).delete(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (terdaftar == true)
                const SiapPil(teks: 'Wajah terdaftar', ikon: Icons.check_circle_outline, warna: SiapWarna.hijau, latar: SiapWarna.hijauMuda)
              else if (terdaftar == false)
                const SiapPil(teks: 'Belum terdaftar', ikon: Icons.remove_circle_outline, warna: SiapWarna.teksAbu, latar: SiapWarna.abuMuda),
              const Spacer(),
              // TOMBOL REGISTRASI WAJAH AI
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: SiapWarna.indigoMuda,
                  foregroundColor: SiapWarna.indigo,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
                ),
                icon: const Icon(Icons.center_focus_strong_outlined, size: 20),
                label: Text(terdaftar == true ? 'Registrasi Ulang' : 'Daftarkan Wajah'),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RegisterStudentScreen(
                        initialNim: nis,
                        initialName: data['name'],
                        classId: classId,
                        studentDocId: doc.id,
                      ),
                    ),
                  );
                  // Perbarui status wajah setelah kembali dari registrasi
                  _kunciNisTerakhir = '';
                  if (mounted) setState(() {});
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===================================================================
  // TAB 2: JADWAL & MATA PELAJARAN
  // ===================================================================
  static const _warnaMapel = [
    (SiapWarna.indigo, SiapWarna.indigoMuda),
    (Color(0xFF00897B), Color(0xFFE0F2F1)),
    (SiapWarna.oranye, SiapWarna.oranyeMuda),
    (Color(0xFF7E57C2), Color(0xFFEDE7F6)),
    (SiapWarna.biru, SiapWarna.biruMuda),
  ];

  Widget _tabJadwal(String classId, String className) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('schedules').where('classId', isEqualTo: classId).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const SiapKosong(
                  ikon: Icons.calendar_month_outlined,
                  judul: 'Belum ada jadwal untuk kelas ini.',
                  keterangan: 'Tekan tombol di bawah untuk menambah jadwal pelajaran.',
                );
              }

              // Kelompokkan per hari, lalu urutkan jam mulai (hanya urutan tampilan)
              final perHari = <String, List<QueryDocumentSnapshot>>{};
              for (final doc in snapshot.data!.docs) {
                final hari = ((doc.data() as Map<String, dynamic>)['day'] ?? '-').toString();
                perHari.putIfAbsent(hari, () => []).add(doc);
              }
              final hariUrut = perHari.keys.toList()
                ..sort((a, b) {
                  final ia = _urutanHari.indexOf(a), ib = _urutanHari.indexOf(b);
                  return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
                });

              int nomor = 0;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                children: [
                  for (final hari in hariUrut) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 10),
                      child: Text(hari,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SiapWarna.teksAbu)),
                    ),
                    for (final doc in (perHari[hari]!
                      ..sort((a, b) => siapJam((a.data() as Map<String, dynamic>)['startTime'])
                          .compareTo(siapJam((b.data() as Map<String, dynamic>)['startTime'])))))
                      _kartuJadwal(doc, _warnaMapel[nomor++ % _warnaMapel.length]),
                  ],
                ],
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: siapTombol(SiapWarna.indigo, tinggi: 54).copyWith(
                  shape: const WidgetStatePropertyAll(StadiumBorder()),
                ),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.white,
                    shape: siapBentukSheet,
                    builder: (context) => _AddScheduleDialog(classId: classId, className: className),
                  );
                },
                icon: const Icon(Icons.add_alarm),
                label: const Text('Tambah Jadwal Mapel'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kartuJadwal(QueryDocumentSnapshot doc, (Color, Color) warna) {
    final data = doc.data() as Map<String, dynamic>;
    final mulai = siapJam(data['startTime']);
    final selesai = siapJam(data['endTime']);
    return SiapKartu(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      child: Row(
        children: [
          SiapIkonKotak(ikon: Icons.menu_book_outlined, warna: warna.$1, latar: warna.$2, ukuran: 50, bulat: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(siapNamaMapel((data['subjectName'] ?? '-').toString()),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: SiapWarna.teks)),
                const SizedBox(height: 2),
                Text('Guru: ${data['teacherName']}', style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                const SizedBox(height: 8),
                SiapPil(
                  teks: selesai.isEmpty ? mulai : '$mulai – $selesai',
                  ikon: Icons.schedule,
                  warna: SiapWarna.indigo,
                  latar: SiapWarna.indigoMuda,
                ),
              ],
            ),
          ),
          SiapTombolIkon(
            ikon: Icons.delete_outline,
            tooltip: 'Hapus Jadwal',
            onPressed: () => FirebaseFirestore.instance.collection('schedules').doc(doc.id).delete(),
          ),
        ],
      ),
    );
  }

  Widget _tab(IconData ikon, String teks) {
    return Tab(
      height: 52,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(ikon, size: 22), const SizedBox(width: 8), Text(teks)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classId = widget.classData.id;
    final className = widget.classData.name;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: SiapWarna.latar,
        appBar: siapAppBar(
          'Data $className',
          bawah: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.amber, // Garis bawah tab berwarna emas
            indicatorWeight: 4,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
            unselectedLabelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 15),
            tabs: [
              _tab(Icons.people_outline, 'Daftar Siswa'),
              _tab(Icons.calendar_month_outlined, 'Jadwal & Mapel'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _tabSiswa(classId, className),
            _tabJadwal(classId, className),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FORM TAMBAH JADWAL (bottom sheet; logika simpan tetap sama)
// ============================================================================
class _AddScheduleDialog extends StatefulWidget {
  final String classId;
  final String className;
  const _AddScheduleDialog({required this.classId, required this.className});

  @override
  State<_AddScheduleDialog> createState() => _AddScheduleDialogState();
}

class _AddScheduleDialogState extends State<_AddScheduleDialog> {
  bool isLoading = true;
  List<QueryDocumentSnapshot> allTeachersData = [];
  List<DropdownMenuItem<String>> filteredTeacherItems = [];

  final subjectController = TextEditingController();
  String? selectedTeacherId;
  String? selectedTeacherName;
  String selectedDay = 'Senin';
  final startTimeController = TextEditingController(text: '08:00');
  final endTimeController = TextEditingController(text: '09:30');
  final List<String> days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

  @override
  void initState() {
    super.initState();
    _fetchTeachers();
    subjectController.addListener(() {
      _filterDropdownGuru();
    });
  }

  @override
  void dispose() {
    subjectController.dispose();
    startTimeController.dispose();
    endTimeController.dispose();
    super.dispose();
  }

  Future<void> _fetchTeachers() async {
    try {
      final usersSnap = await FirebaseFirestore.instance.collection('users').get();
      if (mounted) {
        setState(() {
          allTeachersData = usersSnap.docs.where((doc) {
            final data = doc.data();
            return (data['role'] ?? '').toString().toLowerCase() == 'guru';
          }).toList();
          isLoading = false;
        });
        _filterDropdownGuru();
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _filterDropdownGuru() {
    setState(() {
      filteredTeacherItems = allTeachersData.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final name = data['name'] ?? 'Tanpa Nama';
        final spec = data['specialty'] ?? 'Umum';
        return DropdownMenuItem<String>(
          value: doc.id,
          child: Text('$name ($spec)', overflow: TextOverflow.ellipsis),
        );
      }).toList();

      if (selectedTeacherId != null) {
        final isStillExist = filteredTeacherItems.any((item) => item.value == selectedTeacherId);
        if (!isStillExist) {
          selectedTeacherId = null;
          selectedTeacherName = null;
        }
      }
    });
  }

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 14),
        child: Text(teks, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: SiapWarna.teks)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: isLoading
            ? const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()))
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SiapPegangan(),
                    Text('Jadwal untuk ${widget.className}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: SiapWarna.teks)),
                    _label('Nama Mapel'),
                    TextField(
                      controller: subjectController,
                      decoration: siapInput(hint: 'cth: Matematika', ikon: Icons.menu_book_outlined),
                    ),

                    _label('Pilih Guru Pengajar'),
                    if (filteredTeacherItems.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text('⚠️ Belum ada guru yang terdaftar di database.', style: TextStyle(color: SiapWarna.merah)),
                      ),
                    DropdownButtonFormField<String>(
                      decoration: siapInput(hint: 'Pilih guru', ikon: Icons.person_outline),
                      isExpanded: true,
                      value: selectedTeacherId,
                      items: filteredTeacherItems,
                      onChanged: (val) {
                        setState(() {
                          selectedTeacherId = val;
                          final dataGuru = allTeachersData.firstWhere((doc) => doc.id == val).data() as Map<String, dynamic>;
                          selectedTeacherName = dataGuru['name'];
                        });
                      },
                    ),

                    _label('Hari'),
                    DropdownButtonFormField<String>(
                      decoration: siapInput(ikon: Icons.calendar_today_outlined),
                      value: selectedDay,
                      items: days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (val) => setState(() => selectedDay = val!),
                    ),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Mulai'),
                              TextField(controller: startTimeController, decoration: siapInput(ikon: Icons.schedule)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Selesai'),
                              TextField(controller: endTimeController, decoration: siapInput(ikon: Icons.schedule)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: siapTombol(SiapWarna.indigo, tinggi: 54),
                      onPressed: () async {
                        if (subjectController.text.isNotEmpty && selectedTeacherId != null) {
                          await FirebaseFirestore.instance.collection('schedules').add({
                            'classId': widget.classId,
                            'className': widget.className,
                            'subjectName': subjectController.text,
                            'teacherId': selectedTeacherId,
                            'teacherName': selectedTeacherName,
                            'day': selectedDay,
                            'startTime': startTimeController.text,
                            'endTime': endTimeController.text,
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                          if (context.mounted) Navigator.pop(context);
                        }
                      },
                      child: const Text('Simpan'),
                    ),
                    const SizedBox(height: 4),
                    siapTombolBatal(context),
                  ],
                ),
              ),
      ),
    );
  }
}
