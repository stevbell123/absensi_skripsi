import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/siap_ui.dart';
import '../attendance/presentation/attendance_view.dart';
import '../academic_management/presentation/beranda_guru_view.dart';
import '../academic_management/presentation/module_management_view.dart';
import '../academic_management/presentation/homeroom_dashboard_view.dart';
import '../academic_management/presentation/profile_view.dart';

class GuruHomePage extends ConsumerStatefulWidget {
  const GuruHomePage({super.key});

  @override
  ConsumerState<GuruHomePage> createState() => _GuruHomePageState();
}

class _GuruHomePageState extends ConsumerState<GuruHomePage> {
  int _currentIndex = 1;
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: Text('Sesi habis, silakan login.')),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .where('homeroomTeacherId', isEqualTo: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: SiapWarna.latar,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        bool isWaliKelas = snapshot.hasData && snapshot.data!.docs.isNotEmpty;

        List<Widget> views = [
          const BerandaGuruView(),
          const AttendanceView(),
          const ModulView(),
        ];

        List<NavigationDestination> destinations = [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.assignment_turned_in_outlined),
            selectedIcon: Icon(Icons.assignment_turned_in),
            label: 'Absensi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Modul',
          ),
        ];

        if (isWaliKelas) {
          views.add(const HomeroomDashboardView());
          destinations.add(
            const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              selectedIcon: Icon(Icons.admin_panel_settings),
              label: 'Wali Kelas',
            ),
          );
        }

        views.add(const ProfileView());
        destinations.add(
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        );

        if (_currentIndex >= views.length) {
          _currentIndex = 1;
        }

        // Beranda punya header indigo sampai ke atas layar; tab lain memakai latar terang.
        final berandaAktif = _currentIndex == 0;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;

            final bool shouldExit = await siapKonfirmasi(
              context,
              ikon: Icons.logout,
              warna: SiapWarna.merah,
              judul: 'Keluar Aplikasi?',
              isi: 'Apakah Anda yakin ingin keluar dari Portal Guru?',
              labelOk: 'Keluar',
            );

            if (shouldExit) {
              SystemNavigator.pop();
            }
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: (berandaAktif ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent),
            child: Scaffold(
              backgroundColor: SiapWarna.latar,
              body: berandaAktif
                  ? views[_currentIndex]
                  : SafeArea(bottom: false, child: views[_currentIndex]),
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
                  destinations: destinations,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
