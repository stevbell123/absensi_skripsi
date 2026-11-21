import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/siap_ui.dart';
import 'module_detail_view.dart'; // PASTIKAN FILE INI NANTI DIBUAT/ADA

class ModulView extends StatefulWidget {
  const ModulView({super.key});

  @override
  State<ModulView> createState() => _ModulViewState();
}

class _ModulViewState extends State<ModulView> {
  bool _isAdmin = false;
  bool _isLoading = true;

  final List<int> _levels = const [1, 2, 3, 4, 5, 6];

  /// Warna pastel per kelas (latar kartu, warna ikon).
  static const _warnaKelas = [
    (Color(0xFFE3F2FD), Color(0xFF1E88E5)),
    (Color(0xFFE8F5E9), Color(0xFF43A047)),
    (Color(0xFFFFF8E1), Color(0xFFE6A100)),
    (Color(0xFFFCE4EC), Color(0xFFD81B60)),
    (Color(0xFFEDE7F6), Color(0xFF7E57C2)),
    (Color(0xFFE0F2F1), Color(0xFF00897B)),
  ];

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  // Cek apakah user yang sedang login adalah Admin
  Future<void> _checkUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _isAdmin = data['role'].toString().toLowerCase() == 'admin';
        });
      }
    }
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiapWarna.latar,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                const Text('Bank Modul Belajar',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24, color: SiapWarna.teks)),
                const SizedBox(height: 4),
                const Text('Kelola dan unduh materi pembelajaran',
                    style: TextStyle(fontSize: 15, color: SiapWarna.teksAbu)),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _levels.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.08,
                  ),
                  itemBuilder: (context, index) {
                    final level = _levels[index];
                    final (latar, warna) = _warnaKelas[index % _warnaKelas.length];
                    return Material(
                      color: latar,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          // Masuk ke halaman detail modul, sekalian lempar status Admin-nya!
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ModuleDetailView(
                                level: level.toString(),
                                isAdmin: _isAdmin,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SiapIkonKotak(ikon: Icons.menu_book_outlined, warna: warna, latar: Colors.white, ukuran: 48),
                              const Spacer(),
                              Text('Kelas $level',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: SiapWarna.teks)),
                              const SizedBox(height: 2),
                              const Row(
                                children: [
                                  Text('Lihat modul', style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                                  SizedBox(width: 2),
                                  Icon(Icons.chevron_right, size: 18, color: SiapWarna.teksAbu),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
