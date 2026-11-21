import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/siap_ui.dart';
import '../academic_management/presentation/academic_main_view.dart';
import '../academic_management/presentation/user_management_view.dart';
import '../academic_management/presentation/beranda_admin_view.dart';
import '../academic_management/presentation/module_management_view.dart';
import '../academic_management/presentation/profile_view.dart';
import '../academic_management/presentation/inbox_admin_view.dart';

final unreadReportsProvider = StreamProvider.autoDispose<int>((ref) {
  return FirebaseFirestore.instance
      .collection('laporan_bantuan')
      .where('status', isEqualTo: 'Menunggu')
      .snapshots()
      .map((snapshot) => snapshot.docs.length);
});

class AdminHomePage extends ConsumerStatefulWidget {
  const AdminHomePage({super.key});

  @override
  ConsumerState<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends ConsumerState<AdminHomePage> {
  int _currentIndex = 0;

  final List<Widget> _views = [
    const BerandaAdminView(),
    const AcademicMainView(),
    const ModulView(),
    const ProfileView(),
  ];

  // --- POP-UP TENTANG APLIKASI ---
  void _showAboutApp(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: siapJudulDialog('Tentang Aplikasi', ikon: Icons.info_outline),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edunara – Presensi Wajah & Akademik Sekolah',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks),
              ),
              SizedBox(height: 12),
              Text(
                'Aplikasi ini dirancang dan dikembangkan secara khusus sebagai bagian dari instrumen penelitian untuk Tugas Akhir.',
                style: TextStyle(fontSize: 14, height: 1.45, color: SiapWarna.teks),
                textAlign: TextAlign.justify,
              ),
              SizedBox(height: 20),
              Text(
                'Tim Pengembang:',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: SiapWarna.teks),
              ),
              SizedBox(height: 8),
              Text(
                '• Steven David Malau\n• Wan Saka Nasa\n• William Patar Marpaung',
                style: TextStyle(fontSize: 14, height: 1.6, color: SiapWarna.teks)
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup', style: TextStyle(color: SiapWarna.indigo, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ],
        );
      },
    );
  }

  Widget _barisMenu({
    required IconData ikon,
    required String teks,
    required VoidCallback onTap,
    Color warna = SiapWarna.teks,
    Widget? akhiran,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Icon(ikon, color: warna == SiapWarna.teks ? SiapWarna.indigo : warna),
      title: Text(teks, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: warna)),
      trailing: akhiran,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final unreadCountAsync = ref.watch(unreadReportsProvider);
    final unreadCount = unreadCountAsync.valueOrNull ?? 0;

    // Beranda memakai app bar indigo yang menyatu dengan header; tab lain app bar terang.
    final appBarIndigo = _currentIndex == 0;
    final warnaJudul = appBarIndigo ? Colors.white : SiapWarna.teks;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final bool shouldExit = await siapKonfirmasi(
          context,
          ikon: Icons.logout,
          warna: SiapWarna.merah,
          judul: 'Keluar Aplikasi?',
          isi: 'Apakah Anda yakin ingin keluar dari Dashboard Admin?',
          labelOk: 'Keluar',
        );

        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: SiapWarna.latar,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: appBarIndigo ? SiapWarna.indigo : SiapWarna.latar,
          foregroundColor: warnaJudul,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 4,
          title: Text('Dashboard Admin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21, color: warnaJudul)),
          leading: Builder(
            builder: (context) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: Icon(Icons.menu, color: warnaJudul),
                    tooltip: 'Menu',
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: 10,
                      top: 12,
                      child: Container(
                        decoration: BoxDecoration(
                          color: SiapWarna.merah,
                          shape: BoxShape.circle,
                          border: Border.all(color: appBarIndigo ? SiapWarna.indigo : SiapWarna.latar, width: 1.5),
                        ),
                        constraints: const BoxConstraints(minWidth: 11, minHeight: 11),
                      ),
                    ),
                ],
              );
            }
          ),
        ),

        drawer: Drawer(
          backgroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(topRight: Radius.circular(28), bottomRight: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 28, 24, 26),
                      decoration: const BoxDecoration(
                        color: SiapWarna.indigo,
                        borderRadius: BorderRadius.only(topRight: Radius.circular(28)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.admin_panel_settings_outlined, size: 32, color: SiapWarna.indigo),
                          ),
                          SizedBox(height: 16),
                          Text('Administrator', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: Colors.white)),
                          SizedBox(height: 4),
                          Text('Sistem Informasi Akademik', style: TextStyle(fontSize: 14, color: Colors.white70)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _barisMenu(
                      ikon: Icons.people_outline,
                      teks: 'Manajemen Pengguna',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const UserManagementView()));
                      },
                    ),
                    _barisMenu(
                      ikon: Icons.inbox_outlined,
                      teks: 'Inbox Laporan',
                      akhiran: unreadCount > 0
                          ? Container(
                              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 7),
                              decoration: BoxDecoration(color: SiapWarna.merah, borderRadius: BorderRadius.circular(13)),
                              child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const InboxAdminView()));
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      child: Divider(color: SiapWarna.garis, height: 1),
                    ),
                    _barisMenu(
                      ikon: Icons.info_outline,
                      teks: 'Tentang Aplikasi',
                      warna: SiapWarna.teksAbu,
                      onTap: () {
                        Navigator.pop(context); // Menutup drawer dulu
                        _showAboutApp(context); // Lalu memunculkan pop-up
                      },
                    ),
                  ],
                ),
              ),

              const Padding(
                padding: EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Edunara v0.1.0', style: TextStyle(color: SiapWarna.teksAbu, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              )
            ],
          ),
        ),

        body: _views[_currentIndex],

        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final aktif = states.contains(WidgetState.selected);
              return TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                color: aktif ? SiapWarna.indigo : SiapWarna.teksAbu,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                  color: states.contains(WidgetState.selected) ? SiapWarna.indigo : SiapWarna.teksAbu,
                )),
          ),
          child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: SiapWarna.indigoMuda,
          elevation: 3,
          shadowColor: const Color(0x22303F9F),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: SiapWarna.indigo), label: 'Beranda'),
            NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school, color: SiapWarna.indigo), label: 'Akademik'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book, color: SiapWarna.indigo), label: 'Modul'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: SiapWarna.indigo), label: 'Profil'),
          ],
        ),
        ),
      ),
    );
  }
}
