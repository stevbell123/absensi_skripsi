import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/siap_ui.dart';
import 'class_management_view.dart' show lencanaKelas;

class BerandaGuruView extends StatefulWidget {
  const BerandaGuruView({super.key});

  @override
  State<BerandaGuruView> createState() => _BerandaGuruViewState();
}

class _BerandaGuruViewState extends State<BerandaGuruView> {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;

  String _getTodayString() {
    int weekday = DateTime.now().weekday;
    switch (weekday) {
      case 1: return 'Senin';
      case 2: return 'Selasa';
      case 3: return 'Rabu';
      case 4: return 'Kamis';
      case 5: return 'Jumat';
      case 6: return 'Sabtu';
      case 7: return 'Minggu';
      default: return 'Senin';
    }
  }

  String _sapaan() {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi,';
    if (jam < 15) return 'Selamat siang,';
    if (jam < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  Future<void> _ajukanIzin(String scheduleId) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.person_off_outlined,
      warna: SiapWarna.oranye,
      judul: 'Konfirmasi Izin',
      isi: 'Apakah Anda yakin tidak bisa hadir pada kelas ini? Sistem akan memberitahu Admin untuk mencarikan guru pengganti.',
      labelOk: 'Ya, Ajukan Izin',
    );
    if (!ok) return;
    await FirebaseFirestore.instance.collection('schedules').doc(scheduleId).update({
      'isAbsent': true,
      'substituteTeacherId': null,
      'substituteTeacherName': null,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Izin diajukan!'), backgroundColor: Colors.green));
    }
  }

  /// Header indigo sampai ke atas layar: sapaan, nama guru, tanggal, avatar.
  Widget _header() {
    final atas = MediaQuery.of(context).padding.top;
    final tanggal = DateFormat('EEEE, d MMMM y', 'id_ID').format(DateTime.now());
    return Container(
      height: atas + 150,
      padding: EdgeInsets.fromLTRB(20, atas + 16, 20, 0),
      alignment: Alignment.topLeft,
      decoration: const BoxDecoration(
        color: SiapWarna.indigo,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
      ),
      // Nama guru dibaca dari dokumen akun sendiri (hanya baca)
      child: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
        builder: (context, snap) {
          final data = snap.data?.data() as Map<String, dynamic>?;
          final nama = (data?['name'] ?? 'Bapak/Ibu Guru').toString();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_sapaan(), style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(nama,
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
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white38, width: 4),
                ),
                child: Text(siapInisial(nama),
                    style: const TextStyle(color: SiapWarna.indigo, fontSize: 24, fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _kartuJadwal(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final className = data['className'] ?? 'Kelas';
    final subjectName = (data['subjectName'] ?? 'Mapel').toString();
    final isAbsent = data['isAbsent'] ?? false;
    final substituteName = data['substituteTeacherName'];
    final mulai = siapJam(data['startTime']);
    final selesai = siapJam(data['endTime']);

    return SiapKartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (mulai.isNotEmpty)
                SiapPil(
                  teks: selesai.isEmpty ? mulai : '$mulai – $selesai',
                  ikon: Icons.schedule,
                  warna: SiapWarna.indigo,
                  latar: SiapWarna.indigoMuda,
                  ukuranHuruf: 14,
                ),
              const Spacer(),
              if (isAbsent)
                Flexible(
                  flex: 3,
                  child: SiapPil(
                    teks: substituteName != null ? 'Diganti: $substituteName' : 'Menunggu Pengganti',
                    warna: SiapWarna.merah,
                    latar: SiapWarna.merahMuda,
                    ukuranHuruf: 14,
                  ),
                )
              else
                const SiapPil(teks: '● Terjadwal', warna: SiapWarna.hijau, latar: SiapWarna.hijauMuda, ukuranHuruf: 14),
            ],
          ),
          const SizedBox(height: 12),
          Text('$className – ${siapNamaMapel(subjectName)}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: SiapWarna.teks)),
          if (!isAbsent) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: siapTombolGaris(SiapWarna.merah, tinggi: 48),
                onPressed: () => _ajukanIzin(doc.id),
                icon: const Icon(Icons.person_off_outlined),
                label: const Text('Saya Berhalangan Hadir'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _getTodayString();

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // HEADER + GRAFIK CAROUSEL (BISA DIGESER) yang menumpang di bawah header
          Stack(
            children: [
              _header(),
              if (currentUserId != null)
                Padding(
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 112),
                  child: _DashboardChartsCarousel(currentUserId: currentUserId!),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // DAFTAR JADWAL HARI INI
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined, color: SiapWarna.indigo, size: 22),
                SizedBox(width: 8),
                Text('Jadwal Mengajar Hari Ini',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
              ],
            ),
          ),

          currentUserId == null
            ? const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text('Silakan login.')))
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('schedules')
                    .where('teacherId', isEqualTo: currentUserId)
                    .where('day', isEqualTo: today)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: SiapKartu(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: SiapKosong(
                          ikon: Icons.event_outlined,
                          judul: 'Tidak ada jadwal mengajar hari ini.',
                          keterangan: 'Selamat beristirahat, Bapak/Ibu.',
                        ),
                      ),
                    );
                  }

                  // Urutkan menurut jam mulai (hanya urutan tampilan)
                  final schedules = [...snapshot.data!.docs]
                    ..sort((a, b) => siapJam((a.data() as Map<String, dynamic>)['startTime'])
                        .compareTo(siapJam((b.data() as Map<String, dynamic>)['startTime'])));

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(children: schedules.map(_kartuJadwal).toList()),
                  );
                },
              ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ============================================================================
// WIDGET KHUSUS UNTUK CAROUSEL GRAFIK (SLIDER)
// ============================================================================
class _DashboardChartsCarousel extends StatefulWidget {
  final String currentUserId;
  const _DashboardChartsCarousel({required this.currentUserId});

  @override
  State<_DashboardChartsCarousel> createState() => _DashboardChartsCarouselState();
}

class _DashboardChartsCarouselState extends State<_DashboardChartsCarousel> {
  final PageController _pageController = PageController();
  // INI ADALAH KUNCI RAHASIA AGAR GRAFIK TIDAK REFRESH
  final ValueNotifier<int> _currentPageNotifier = ValueNotifier<int>(0);

  @override
  void dispose() {
    _pageController.dispose();
    _currentPageNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('classes').where('homeroomTeacherId', isEqualTo: widget.currentUserId).snapshots(),
      builder: (context, classSnap) {
        bool isWaliKelas = false;
        String? waliClassId;
        String? waliClassName;

        if (classSnap.hasData && classSnap.data!.docs.isNotEmpty) {
          isWaliKelas = true;
          final doc = classSnap.data!.docs.first;
          waliClassId = doc.id;
          waliClassName = (doc.data() as Map<String, dynamic>)['name'] ?? 'Kelas';
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('schedules').where('teacherId', isEqualTo: widget.currentUserId).snapshots(),
          builder: (context, scheduleSnap) {

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('attendance').snapshots(),
              builder: (context, attendanceSnap) {
                if (attendanceSnap.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 290, child: Center(child: CircularProgressIndicator()));
                }

                final allAttendance = attendanceSnap.data?.docs ?? [];

                // --- Grafik 1: persen hadir per kelas & mapel yang saya ajar ---
                Map<String, int> totalHadirMapel = {};
                Map<String, int> totalSiswaMapel = {};
                final kelasSaya = <String>{};

                if (scheduleSnap.hasData) {
                  List<String> myScheduleIds = scheduleSnap.data!.docs.map((d) => d.id).toList();

                  for (var doc in allAttendance) {
                    final data = doc.data() as Map<String, dynamic>;
                    if (myScheduleIds.contains(data['scheduleId'])) {
                      kelasSaya.add((data['className'] ?? '').toString());
                    }
                  }
                  final banyakKelas = kelasSaya.length > 1;

                  for (var doc in allAttendance) {
                    final data = doc.data() as Map<String, dynamic>;
                    if (myScheduleIds.contains(data['scheduleId'])) {
                      final mapel = siapNamaMapel((data['subjectName'] ?? 'Mapel').toString());
                      // Nama kelas ikut ditampilkan hanya bila guru mengajar lebih dari satu kelas
                      String label = banyakKelas ? '${lencanaKelas((data['className'] ?? '').toString())} $mapel' : mapel;

                      if (!totalHadirMapel.containsKey(label)) {
                        totalHadirMapel[label] = 0;
                        totalSiswaMapel[label] = 0;
                      }

                      List<dynamic> records = data['records'] ?? [];
                      totalSiswaMapel[label] = totalSiswaMapel[label]! + records.length;
                      totalHadirMapel[label] = totalHadirMapel[label]! + records.where((r) => r['status'] == 'hadir').length;
                    }
                  }
                }

                // --- Grafik 2: sebaran status seluruh absensi kelas wali ---
                final statusWali = <String, int>{'hadir': 0, 'izin': 0, 'sakit': 0, 'alpa': 0};

                if (isWaliKelas && waliClassId != null) {
                  for (var doc in allAttendance) {
                    final data = doc.data() as Map<String, dynamic>;
                    if (data['classId'] == waliClassId) {
                      List<dynamic> records = data['records'] ?? [];
                      for (final r in records) {
                        final s = (r['status'] ?? '').toString().toLowerCase();
                        if (statusWali.containsKey(s)) statusWali[s] = statusWali[s]! + 1;
                      }
                    }
                  }
                }

                List<Widget> chartPages = [
                  _KartuGrafikMapel(
                    key: const ValueKey('chart_mapel'), // Kunci Identitas Grafik
                    hadirData: totalHadirMapel,
                    siswaData: totalSiswaMapel,
                  ),
                ];

                if (isWaliKelas) {
                  chartPages.add(
                    _KartuGrafikWali(
                      key: const ValueKey('chart_wali'), // Kunci Identitas Grafik
                      judul: 'Pantauan Kelas Wali (${lencanaKelas(waliClassName ?? 'Kelas')})',
                      jumlahStatus: statusWali,
                    ),
                  );
                }

                return Column(
                  children: [
                    SizedBox(
                      height: 290,
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (index) => _currentPageNotifier.value = index, // Hanya mengubah memori titik, BUKAN mereset grafik
                        children: chartPages,
                      ),
                    ),
                    if (chartPages.length > 1)
                      // Pembungkus khusus untuk indikator titik
                      ValueListenableBuilder<int>(
                        valueListenable: _currentPageNotifier,
                        builder: (context, currentPage, child) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(chartPages.length, (index) {
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                height: 8,
                                width: currentPage == index ? 24 : 8,
                                decoration: BoxDecoration(
                                  color: currentPage == index ? SiapWarna.indigo : SiapWarna.indigoGaris,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          );
                        }
                      )
                  ],
                );
              },
            );
          },
        );
      }
    );
  }
}

/// Bingkai kartu grafik putih (margin samping 20).
class _BingkaiGrafik extends StatelessWidget {
  const _BingkaiGrafik({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: siapBayangan,
      ),
      child: child,
    );
  }
}

Widget _grafikKosong(String judul) {
  return _BingkaiGrafik(
    child: SiapKosong(ikon: Icons.bar_chart_rounded, judul: judul, keterangan: 'Belum ada data absensi.'),
  );
}

// ============================================================================
// GRAFIK 1: KEHADIRAN MAPEL SAYA (batang tegak, dikunci agar tidak refresh)
// ============================================================================
class _KartuGrafikMapel extends StatefulWidget {
  final Map<String, int> hadirData;
  final Map<String, int> siswaData;

  const _KartuGrafikMapel({super.key, required this.hadirData, required this.siswaData});

  @override
  State<_KartuGrafikMapel> createState() => _KartuGrafikMapelState();
}

class _KartuGrafikMapelState extends State<_KartuGrafikMapel> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    const judul = 'Kehadiran Mapel Saya';
    if (widget.hadirData.isEmpty) return _grafikKosong(judul);

    final labels = widget.hadirData.keys.toList();
    Widget batang(String key) {
      final total = widget.siswaData[key]!;
      final persen = total == 0 ? 0.0 : widget.hadirData[key]! / total;
      // Warna sama dengan aturan lama: >= 80% indigo, >= 50% oranye, sisanya merah
      final warna = persen >= 0.8 ? SiapWarna.indigo : (persen >= 0.5 ? SiapWarna.oranye : SiapWarna.merah);
      return SizedBox(
        width: 76,
        child: Column(
          children: [
            Text('${(persen * 100).round()}%',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: warna)),
            const SizedBox(height: 6),
            Expanded(
              child: Container(
                width: 46,
                alignment: Alignment.bottomCenter,
                decoration: BoxDecoration(color: SiapWarna.abuMuda, borderRadius: BorderRadius.circular(12)),
                child: FractionallySizedBox(
                  heightFactor: persen.clamp(0.0, 1.0),
                  widthFactor: 1,
                  child: Container(decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(12))),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(key,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    return _BingkaiGrafik(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(judul, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
          const SizedBox(height: 14),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final barisan = Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: labels.map(batang).toList(),
                );
                // Banyak mapel: bisa digeser ke samping
                if (labels.length * 76 <= c.maxWidth) return SizedBox(width: c.maxWidth, child: barisan);
                return SingleChildScrollView(scrollDirection: Axis.horizontal, child: barisan);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// GRAFIK 2: PANTAUAN KELAS WALI (batang mendatar per status)
// ============================================================================
class _KartuGrafikWali extends StatefulWidget {
  final String judul;
  final Map<String, int> jumlahStatus;

  const _KartuGrafikWali({super.key, required this.judul, required this.jumlahStatus});

  @override
  State<_KartuGrafikWali> createState() => _KartuGrafikWaliState();
}

class _KartuGrafikWaliState extends State<_KartuGrafikWali> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final total = widget.jumlahStatus.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return _grafikKosong(widget.judul);

    Widget baris(String label, String kunci, Color warna, Color latar) {
      final persen = widget.jumlahStatus[kunci]! / total;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: SiapWarna.teks)),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: persen, minHeight: 12, color: warna, backgroundColor: latar),
              ),
            ),
            SizedBox(
              width: 52,
              child: Text('${(persen * 100).round()}%',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: warna)),
            ),
          ],
        ),
      );
    }

    return _BingkaiGrafik(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.judul, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
          const SizedBox(height: 10),
          baris('Hadir', 'hadir', SiapWarna.hijau, SiapWarna.abuMuda),
          baris('Izin', 'izin', SiapWarna.biru, SiapWarna.abuMuda),
          baris('Sakit', 'sakit', SiapWarna.kuning, SiapWarna.abuMuda),
          baris('Alpa', 'alpa', SiapWarna.merah, SiapWarna.abuMuda),
        ],
      ),
    );
  }
}
