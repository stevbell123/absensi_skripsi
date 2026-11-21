import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'attendance_providers.dart';
import '../widgets/pdf_export_service.dart';
import '../models/attendance_model.dart';
import 'AttendanceScreen.dart';
import '../../research/research_config.dart';
import '../../research/research_logger.dart';
import '../../auth/data/models/user_model.dart';
import '../../../core/utils/nis_siswa.dart';
import '../../../core/theme/siap_ui.dart';

class AttendanceView extends ConsumerStatefulWidget {
  const AttendanceView({super.key});

  @override
  ConsumerState<AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends ConsumerState<AttendanceView> {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;
  
  String? _selectedScheduleId;
  Map<String, dynamic>? _selectedScheduleData;
  DateTime _selectedDate = DateTime.now();
  List<AttendanceRecord> _records = [];
  bool _isLoadingData = false;
  bool _isSubstituteMode = false;

  // --- Mode Penelitian (RM 3): pencatatan sesi absensi wajah vs manual ---
  // Sesi dimulai saat daftar siswa tampil dan berakhir saat "Simpan Absensi".
  // Jika scan wajah dipakai, status hasil scan disimpan untuk menghitung koreksi guru.
  String? _sesiId;
  DateTime? _sesiMulai;
  Duration _durasiScan = Duration.zero;
  Map<String, AttendanceStatus>? _statusSetelahScan;

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_selectedDate);

  @override
  void initState() {
    super.initState();
    ResearchConfig.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _mulaiSesi() {
    _sesiId = 'sesi_${DateTime.now().millisecondsSinceEpoch}';
    _sesiMulai = DateTime.now();
    _durasiScan = Duration.zero;
    _statusSetelahScan = null;
  }

  /// [waktuSimpan] dan [durasiSinkron]: saat guru menekan Simpan dan lama sampai
  /// Firestore mengonfirmasi penulisan (Bab III, waktu sinkronisasi).
  Future<void> _catatSesi({DateTime? waktuSimpan, Duration? durasiSinkron}) async {
    if (!ResearchConfig.aktif || _sesiMulai == null) return;

    final selesai = DateTime.now();
    final scan = _statusSetelahScan;
    final bool pakaiWajah = scan != null;
    final int n = _records.length;

    int koreksiTotal = 0, jadiHadir = 0, batalHadir = 0;
    if (scan != null) {
      for (final r in _records) {
        final statusScan = scan[r.studentId];
        if (statusScan == null) continue;
        if (statusScan != r.status) koreksiTotal++;
        final scanHadir = statusScan == AttendanceStatus.hadir;
        final akhirHadir = r.status == AttendanceStatus.hadir;
        if (!scanHadir && akhirHadir) jadiHadir++; // terlewat oleh scan
        if (scanHadir && !akhirHadir) batalHadir++; // salah ditandai hadir oleh scan
      }
    }

    double detik(Duration d) => double.parse((d.inMilliseconds / 1000).toStringAsFixed(1));

    await ResearchLogger.catatSesi({
      'sesi_id': _sesiId,
      'waktu_mulai': _sesiMulai!.toIso8601String(),
      'waktu_selesai': selesai.toIso8601String(),
      'metode': pakaiWajah ? 'wajah' : 'manual',
      'kelas': _selectedScheduleData?['className'] ?? '',
      'mapel': _selectedScheduleData?['subjectName'] ?? '',
      'tanggal': _formattedDate,
      'jumlah_siswa': n,
      'durasi_total_detik': detik(selesai.difference(_sesiMulai!)),
      'durasi_scan_detik': pakaiWajah ? detik(_durasiScan) : '',
      'hadir_hasil_scan':
          scan != null ? scan.values.where((s) => s == AttendanceStatus.hadir).length : '',
      'hadir_akhir': _records.where((r) => r.status == AttendanceStatus.hadir).length,
      'koreksi_total': pakaiWajah ? koreksiTotal : '',
      'koreksi_jadi_hadir': pakaiWajah ? jadiHadir : '',
      'koreksi_batal_hadir': pakaiWajah ? batalHadir : '',
      'kesesuaian_scan_persen': pakaiWajah && n > 0
          ? double.parse(((n - jadiHadir - batalHadir) * 100 / n).toStringAsFixed(2))
          : '',
      'kondisi_cahaya': ResearchConfig.kondisiCahaya,
      'clahe': pakaiWajah ? (ResearchConfig.efektifClahe ? 1 : 0) : '',
      'mode_verifikasi': pakaiWajah ? ResearchConfig.labelVerifikasi : '',
      'waktu_simpan': waktuSimpan?.toIso8601String() ?? '',
      'durasi_sinkron_detik': durasiSinkron != null
          ? double.parse((durasiSinkron.inMilliseconds / 1000).toStringAsFixed(3))
          : '',
    });
    _sesiMulai = null;
  }

  int _getDayOfWeek(String dayName) {
    switch (dayName.toLowerCase().trim()) {
      case 'senin': return DateTime.monday;
      case 'selasa': return DateTime.tuesday;
      case 'rabu': return DateTime.wednesday;
      case 'kamis': return DateTime.thursday;
      case 'jumat': return DateTime.friday;
      case 'sabtu': return DateTime.saturday;
      case 'minggu': return DateTime.sunday;
      default: return 0;
    }
  }

  Future<void> _fetchAttendanceData() async {
    if (_selectedScheduleId == null || _selectedScheduleData == null) return;
    setState(() => _isLoadingData = true);
    
    try {
      final dataSource = ref.read(attendanceDataSourceProvider);
      final classId = _selectedScheduleData!['classId'];
      
      final existingData = await dataSource.getAttendance(_selectedScheduleId!, _formattedDate);

      // NIS setiap siswa (aturan sama dengan registrasi wajah) agar hasil pengenalan
      // dicocokkan ke baris daftar hadir lewat NIS, bukan lewat nama.
      String nisDari(UserModel s) => nisDariDataSiswa({'nisNip': s.nisNip, 'email': s.email});

      if (existingData != null) {
        // Catatan lama belum menyimpan NIS: lengkapi dari daftar siswa kelas (bila terbaca)
        final records = existingData.records;
        if (records.any((r) => r.nis == null)) {
          try {
            final students = await dataSource.getStudentsByClass(classId);
            final nisPerSiswa = {for (final s in students) s.id: nisDari(s)};
            for (final r in records) {
              final nis = nisPerSiswa[r.studentId] ?? '';
              if (r.nis == null && nis.isNotEmpty) r.nis = nis;
            }
          } catch (e) {
            debugPrint('[Absensi] Daftar siswa tidak terbaca, NIS catatan lama tidak dilengkapi: $e');
          }
        }
        setState(() => _records = records);
      } else {
        final students = await dataSource.getStudentsByClass(classId);
        setState(() {
          _records = students.map((s) {
            final nis = nisDari(s);
            return AttendanceRecord(
              studentId: s.id,
              studentName: s.name,
              nis: nis.isEmpty ? null : nis,
              status: AttendanceStatus.alpa,
            );
          }).toList();
        });
      }
      _mulaiSesi();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat: $e')));
      setState(() => _records = []);
    } finally {
      setState(() => _isLoadingData = false);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    if (_selectedScheduleData == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih jadwal mapel terlebih dahulu!')));
      return;
    }

    final targetDayString = _selectedScheduleData!['day'] as String;
    final targetDayInt = _getDayOfWeek(targetDayString);

    if (targetDayInt == 0) return;

    DateTime initialValidDate = DateTime.now();
    while (initialValidDate.weekday != targetDayInt) {
      initialValidDate = initialValidDate.subtract(const Duration(days: 1));
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialValidDate,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(), 
      selectableDayPredicate: (DateTime val) => val.weekday == targetDayInt, 
      helpText: 'Pilih Tanggal (Hanya Hari $targetDayString)',
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _fetchAttendanceData();
    }
  }

  Future<void> _saveData() async {
    if (_selectedScheduleId == null || _records.isEmpty) return;
    
    final model = AttendanceModel(
      id: '', 
      scheduleId: _selectedScheduleId!,
      classId: _selectedScheduleData!['classId'], 
      className: _selectedScheduleData!['className'],
      subjectName: _selectedScheduleData!['subjectName'],
      date: _formattedDate, 
      records: _records,
    );
    
    final docId = '${model.scheduleId}_${model.date}';
    final dataToSave = model.toMap();
    if (_isSubstituteMode) dataToSave['recordedBySubstitute'] = currentUserId;

    try {
      // Saat offline, await baru selesai setelah koneksi kembali dan server mengonfirmasi
      final waktuSimpan = DateTime.now();
      final sw = Stopwatch()..start();
      await FirebaseFirestore.instance.collection('attendance').doc(docId).set(dataToSave, SetOptions(merge: true));
      sw.stop();
      // Catat sesi SEBELUM status direset di bawah
      await _catatSesi(waktuSimpan: waktuSimpan, durasiSinkron: sw.elapsed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tersimpan!'), backgroundColor: Colors.green));
        setState(() {
          for (var record in _records) {
            record.status = AttendanceStatus.alpa;
            record.waktu = null;
            record.jarak = null;
          }
        });
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
    }
  }

  // ==========================================================
  // TAMPILAN (desain Figma "Skripsi UI – Modul & Registrasi Wajah", hal. 14–15)
  // Hanya tampilan; logika muat/simpan/catat sesi di atas tidak berubah.
  // ==========================================================
  static (Color, Color) _warnaStatus(AttendanceStatus s) {
    switch (s) {
      case AttendanceStatus.hadir: return (SiapWarna.hijau, SiapWarna.hijauMuda);
      case AttendanceStatus.izin: return (SiapWarna.biru, SiapWarna.biruMuda);
      case AttendanceStatus.sakit: return (SiapWarna.kuning, SiapWarna.kuningMuda);
      case AttendanceStatus.alpa: return (SiapWarna.merah, SiapWarna.merahMuda);
    }
  }

  void _cetakPdf() {
    final model = AttendanceModel(
      id: '',
      scheduleId: _selectedScheduleId!,
      classId: _selectedScheduleData!['classId'],
      className: _selectedScheduleData!['className'],
      subjectName: _selectedScheduleData!['subjectName'],
      date: _formattedDate,
      records: _records
    );
    PdfExportService.generateAndPrintAttendance(model);
  }

  Future<void> _bukaPindaiWajah() async {
    final mulaiScan = DateTime.now();
    final updatedRecords = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AttendanceScreen(
          records: _records,
          classId: _selectedScheduleData!['classId'], // Diperlukan untuk sinkronisasi embedding wajah kelas ini
          sesiId: _sesiId,
        ),
      ),
    );

    if (updatedRecords != null) {
      setState(() {
        _records = updatedRecords;
      });
    }

    // Simpan status hasil scan (sebelum dikoreksi guru) untuk RM 3
    _durasiScan += DateTime.now().difference(mulaiScan);
    _statusSetelahScan = {for (final r in _records) r.studentId: r.status};
  }

  Widget _judul() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Input Absensi',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: SiapWarna.teks),
            ),
          ),
          if (_records.isNotEmpty && _selectedScheduleData != null) ...[
            SiapTombolIkon(
              ikon: Icons.print_outlined,
              warna: SiapWarna.indigo,
              latar: SiapWarna.indigoMuda,
              tooltip: 'Cetak PDF',
              ukuran: 42,
              onPressed: _cetakPdf,
            ),
            const SizedBox(width: 8),
          ],
          // Penanda saja: Mode Penelitian hanya diatur dari Developer Control Panel
          if (ResearchConfig.aktif)
            Tooltip(
              message: 'Mode Penelitian aktif (sesi dicatat)',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: SiapWarna.oranyeMuda,
                  border: Border.all(color: SiapWarna.oranye, width: 1.4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.science_outlined, color: SiapWarna.oranye, size: 16),
                    SizedBox(width: 4),
                    Text('Penelitian',
                        style: TextStyle(color: SiapWarna.oranye, fontSize: 13, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kartuPengaturan() {
    return SiapKartu(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mode Guru Pengganti',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks)),
                    SizedBox(height: 2),
                    Text('Aktifkan jika mewakili absen guru lain',
                        style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                  ],
                ),
              ),
              Switch(
                value: _isSubstituteMode,
                activeThumbColor: Colors.white,
                activeTrackColor: SiapWarna.oranye,
                onChanged: (bool value) {
                  setState(() {
                    _isSubstituteMode = value;
                    _selectedScheduleId = null;
                    _selectedScheduleData = null;
                    _records.clear();
                  });
                },
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: SiapWarna.garis),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: StreamBuilder<QuerySnapshot>(
                  stream: _isSubstituteMode
                    ? FirebaseFirestore.instance.collection('schedules').snapshots()
                    : FirebaseFirestore.instance.collection('schedules').where('teacherId', isEqualTo: currentUserId).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(height: 56, child: Center(child: CircularProgressIndicator()));
                    }
                    final schedules = snapshot.data?.docs ?? [];
                    if (schedules.isEmpty) {
                      return DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: siapInput(hint: 'Pilih Jadwal'),
                        items: const [],
                        onChanged: null,
                        hint: const Text('Belum ada jadwal', style: TextStyle(color: SiapWarna.merah)),
                      );
                    }

                    return DropdownButtonFormField<String>(
                      decoration: siapInput(hint: 'Pilih Jadwal'),
                      value: _selectedScheduleId,
                      isExpanded: true,
                      hint: const Text('Pilih Jadwal'),
                      items: schedules.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: Text('${data['className']} – ${siapNamaMapel((data['subjectName'] ?? '').toString())}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedScheduleId = val;
                          _selectedScheduleData = schedules.firstWhere((d) => d.id == val).data() as Map<String, dynamic>;
                          _selectedDate = DateTime.now();
                        });
                        _fetchAttendanceData();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _selectDate(context),
                  child: Container(
                    height: 58,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: SiapWarna.garis, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, color: SiapWarna.indigo, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Tanggal', style: TextStyle(fontSize: 12, color: SiapWarna.teksAbu)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(DateFormat('dd MMM yyyy', 'id_ID').format(_selectedDate),
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Absen Otomatis via AI'),
              style: siapTombol(SiapWarna.indigo, tinggi: 52).copyWith(
                backgroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.disabled) ? SiapWarna.abuMuda : SiapWarna.indigo),
                foregroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.disabled) ? SiapWarna.teksAbu : Colors.white),
              ),
              onPressed: _selectedScheduleId == null || _records.isEmpty ? null : _bukaPindaiWajah,
            ),
          ),
        ],
      ),
    );
  }

  /// Ringkasan jumlah per status dari daftar yang sedang diisi (hanya tampilan).
  Widget _ringkasanStatus() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Row(
        children: AttendanceStatus.values.map((s) {
          final (warna, latar) = _warnaStatus(s);
          final n = _records.where((r) => r.status == s).length;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SiapPil(teks: '${s.label} $n', warna: warna, latar: latar, ukuranHuruf: 15),
          );
        }).toList(),
      ),
    );
  }

  Widget _pilihanStatus(AttendanceRecord record) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: SiapWarna.abuMuda, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: AttendanceStatus.values.map((s) {
          final dipilih = record.status == s;
          final (warna, _) = _warnaStatus(s);
          return Expanded(
            child: Material(
              color: dipilih ? warna : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () => setState(() => record.status = s),
                child: SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      s.label,
                      style: TextStyle(
                        fontWeight: dipilih ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 15,
                        color: dipilih ? Colors.white : SiapWarna.teks,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _daftarSiswa() {
    if (_isLoadingData) return const Center(child: CircularProgressIndicator());
    if (_selectedScheduleId == null) {
      return const SiapKosong(
        ikon: Icons.checklist_rtl,
        judul: 'Pilih jadwal terlebih dahulu',
        keterangan: 'Daftar siswa akan muncul setelah jadwal dipilih.',
      );
    }
    if (_records.isEmpty) {
      return const SiapKosong(ikon: Icons.groups_outlined, judul: 'Belum ada siswa di kelas ini.');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      itemCount: _records.length,
      itemBuilder: (ctx, i) {
        final record = _records[i];
        return SiapKartu(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SiapAvatar(nama: record.studentName, warna: SiapWarna.biru, latar: SiapWarna.biruMuda, ukuran: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(siapNamaRapi(record.studentName),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _pilihanStatus(record),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUserId == null) return const Scaffold(body: Center(child: Text('Belum login.')));

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      // APPBAR DIHAPUS AGAR TIDAK DOUBLE!
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _judul(),
          _kartuPengaturan(),
          if (_records.isNotEmpty && !_isLoadingData) _ringkasanStatus(),
          Expanded(child: _daftarSiswa()),
        ],
      ),
      bottomNavigationBar: _records.isNotEmpty ? Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: ElevatedButton.icon(
          onPressed: _saveData,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Simpan Absensi'),
          style: siapTombol(SiapWarna.indigo, tinggi: 54),
        ),
      ) : null,
    );
  }
}
