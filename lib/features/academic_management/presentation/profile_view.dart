import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/providers/auth_providers.dart';
import '../../auth/presentation/pages/login_page.dart';
import '../../../core/theme/siap_ui.dart';

class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key});

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> {
  final currentUser = FirebaseAuth.instance.currentUser;

  // ==========================================================
  // FUNGSI GANTI PASSWORD (KHUSUS ADMIN)
  // ==========================================================
  void _changePasswordDialog(BuildContext context) {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: siapJudulDialog('Ganti Password', ikon: Icons.lock_outline),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Konfirmasi password lama Anda untuk keamanan.', 
                  style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: oldPasswordController,
                  obscureText: true,
                  decoration: siapInput(label: 'Password Lama', ikon: Icons.lock_outline),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPasswordController,
                  obscureText: true,
                  decoration: siapInput(label: 'Password Baru', ikon: Icons.lock_reset, bantuan: 'Minimal 6 karakter'),
                ),
              ],
            ),
            actions: [
              siapTombolBatal(context),
              ElevatedButton(
                style: siapTombol(SiapWarna.indigo, tinggi: 48),
                onPressed: isLoading ? null : () async {
                  if (oldPasswordController.text.isEmpty) return;
                  if (newPasswordController.text.length < 6) return;
                  
                  setState(() => isLoading = true);
                  try {
                    if (currentUser != null && currentUser!.email != null) {
                      AuthCredential credential = EmailAuthProvider.credential(
                        email: currentUser!.email!, 
                        password: oldPasswordController.text,
                      );
                      await currentUser!.reauthenticateWithCredential(credential);
                      await currentUser!.updatePassword(newPasswordController.text);
                      
                      if (context.mounted) {
                        Navigator.pop(context); 
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Password berhasil diubah!'), 
                            backgroundColor: Colors.green,
                          )
                        );
                      }
                    }
                  } on FirebaseAuthException catch (e) {
                    setState(() => isLoading = false);
                    String errorMsg = 'Terjadi kesalahan';
                    if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
                      errorMsg = 'Password lama salah!';
                    } else if (e.message != null) {
                      errorMsg = e.message!;
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal: $errorMsg'), backgroundColor: Colors.red)
                      );
                    }
                  }
                },
                child: isLoading 
                    ? const SizedBox(
                        width: 16, height: 16, 
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      ) 
                    : const Text('Simpan Password'),
              ),
            ],
          );
        }
      ),
    );
  }

  // ==========================================================
  // FUNGSI INBOX BANTUAN (KHUSUS GURU)
  // ==========================================================
  void _showGuruInboxDialog(BuildContext context, String nama, String nip) {
    final messageController = TextEditingController(text: 'Halo Admin, tolong bantu reset password saya.');
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: siapJudulDialog('Pusat Bantuan', ikon: Icons.support_agent),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sesuai aturan keamanan, Guru tidak diizinkan mengubah password secara mandiri.', 
                  style: TextStyle(fontSize: 14, color: SiapWarna.merah, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: messageController,
                  maxLines: 3,
                  decoration: siapInput(label: 'Pesan untuk Admin'),
                ),
              ],
            ),
            actions: [
              siapTombolBatal(context),
              ElevatedButton(
                style: siapTombol(SiapWarna.indigo, tinggi: 48),
                onPressed: isLoading ? null : () async {
                  setState(() => isLoading = true);
                  try {
                    await FirebaseFirestore.instance.collection('laporan_bantuan').add({
                      'nama': nama,
                      'nomor_induk': nip.isEmpty ? 'Tidak Ada NIP' : nip,
                      'pesan': messageController.text.trim(),
                      'status': 'Menunggu',
                      'tanggal': FieldValue.serverTimestamp(),
                    });
                    
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ Laporan terkirim!'), 
                          backgroundColor: Colors.green,
                        )
                      );
                    }
                  } catch (e) {
                    setState(() => isLoading = false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red)
                      );
                    }
                  }
                },
                child: isLoading 
                    ? const SizedBox(
                        width: 16, height: 16, 
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      ) 
                    : const Text('Kirim ke Admin'),
              ),
            ],
          );
        }
      ),
    );
  }

  Future<void> _keluar(BuildContext context) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.logout,
      warna: SiapWarna.merah,
      judul: 'Keluar Aplikasi?',
      isi: 'Anda perlu masuk lagi untuk memakai aplikasi.',
      labelOk: 'Keluar',
    );
    if (!ok || !context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await FirebaseFirestore.instance.terminate();
      await FirebaseFirestore.instance.clearPersistence();
      await ref.read(authRepositoryProvider).logout();

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
    }
  }

  Widget _barisInfo(IconData ikon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SiapIkonKotak(ikon: ikon, ukuran: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13, color: SiapWarna.teksAbu)),
                const SizedBox(height: 2),
                Text(nilai, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Center(child: Text('Tidak ada user login.'));
    }

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Data profil tidak ditemukan.'));
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final String nama = userData['name'] ?? 'Tanpa Nama';
          final String email = userData['email'] ?? 'Tidak ada email';
          final String role = userData['role'] ?? 'guru';
          final String nip = userData['nip'] ?? '';
          final String peran = role.isEmpty ? '-' : role[0].toUpperCase() + role.substring(1).toLowerCase();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 104,
                  height: 104,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: SiapWarna.indigo, shape: BoxShape.circle, boxShadow: siapBayangan),
                  child: Text(
                    siapInisial(nama),
                    style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(nama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
              const SizedBox(height: 8),
              Center(
                child: SiapPil(teks: role.toUpperCase(), warna: Colors.white, latar: SiapWarna.indigo, ukuranHuruf: 13),
              ),
              const SizedBox(height: 22),
              SiapKartu(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(
                  children: [
                    _barisInfo(Icons.person_outline, 'Nama', nama),
                    const Divider(height: 1, color: SiapWarna.garis),
                    _barisInfo(Icons.mail_outline, 'Email', email),
                    const Divider(height: 1, color: SiapWarna.garis),
                    _barisInfo(Icons.shield_outlined, 'Peran', peran),
                  ],
                ),
              ),
              SiapKartu(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onTap: () {
                  if (role == 'admin' || role == 'developer') {
                    _changePasswordDialog(context);
                  } else {
                    _showGuruInboxDialog(context, nama, nip);
                  }
                },
                child: const Row(
                  children: [
                    SiapIkonKotak(ikon: Icons.lock_outline, ukuran: 44),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text('Ganti Password',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks)),
                    ),
                    Icon(Icons.chevron_right, color: SiapWarna.teksAbu),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                style: siapTombolGaris(SiapWarna.merah, tinggi: 54),
                onPressed: () => _keluar(context),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar Aplikasi'),
              ),
            ],
          );
        },
      ),
    );
  }
}
