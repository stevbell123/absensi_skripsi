import 'package:flutter/material.dart';

import '../../../core/theme/siap_ui.dart';
// Import ini sekarang akan berfungsi karena class-nya sudah benar di file tujuannya
import 'semester_management_view.dart';
import 'class_management_view.dart';

class AcademicMainView extends StatelessWidget {
  const AcademicMainView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: ColoredBox(
        color: SiapWarna.latar,
        child: Column(
          children: [
            // Tombol pilihan berbentuk pil: Semester | Ruang Kelas
            Container(
              margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: SiapWarna.indigoMuda,
                borderRadius: BorderRadius.circular(30),
              ),
              child: TabBar(
                indicator: BoxDecoration(
                  color: SiapWarna.indigo,
                  borderRadius: BorderRadius.circular(26),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: SiapWarna.teksAbu,
                labelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 16),
                unselectedLabelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 16),
                splashBorderRadius: BorderRadius.circular(26),
                tabs: const [
                  Tab(height: 44, text: 'Semester'),
                  Tab(height: 44, text: 'Ruang Kelas'),
                ],
              ),
            ),

            const Expanded(
              child: TabBarView(
                children: [
                  SemesterManagementView(),
                  ClassManagementView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
