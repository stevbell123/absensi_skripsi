import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/theme/siap_ui.dart';

class UserManagementView extends ConsumerStatefulWidget {
  const UserManagementView({super.key});

  @override
  ConsumerState<UserManagementView> createState() => _UserManagementViewState();
}

class _UserManagementViewState extends ConsumerState<UserManagementView> {
  // Pencarian & filter: hanya menyaring tampilan dari data yang sudah dimuat.
  String _cari = '';
  String _filterPeran = 'semua'; // semua | guru | admin

  Future<String?> _registerAuthUser(String email, String password) async {
    FirebaseApp tempApp = await Firebase.initializeApp(
      name: 'tempAuthCreation',
      options: Firebase.app().options,
    );

    try {
      UserCredential userCredential = await FirebaseAuth.instanceFor(app: tempApp)
          .createUserWithEmailAndPassword(email: email, password: password);

      final uid = userCredential.user!.uid;
      await tempApp.delete();
      return uid;
    } catch (e) {
      await tempApp.delete();
      throw Exception(e.toString());
    }
  }

  void _showAddStaffDialog(BuildContext context) {
    final nameController = TextEditingController();
    final nipController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final specialtyController = TextEditingController();
    String selectedRole = 'guru';
    bool isProcessing = false;
    bool sembunyikan = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: siapBentukSheet,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SiapPegangan(),
                      const Text('Tambah Akun Staff',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: SiapWarna.teks)),
                      const SizedBox(height: 4),
                      const Text('Akun ini dipakai guru untuk masuk ke aplikasi.',
                          style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                      const SizedBox(height: 16),
                      TextField(
                        controller: nameController,
                        decoration: siapInput(label: 'Nama Lengkap', ikon: Icons.person_outline),
                        enabled: !isProcessing,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nipController,
                        decoration: siapInput(
                          label: 'NIP / ID Pegawai',
                          ikon: Icons.badge_outlined,
                          bantuan: 'Wajib untuk identifikasi reset password',
                        ),
                        enabled: !isProcessing,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        decoration: siapInput(
                          label: 'Email Login',
                          ikon: Icons.mail_outline,
                          bantuan: 'Gunakan email berbeda jika mereset akun',
                        ),
                        keyboardType: TextInputType.emailAddress,
                        enabled: !isProcessing,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: passwordController,
                        decoration: siapInput(
                          label: 'Password Login',
                          ikon: Icons.lock_outline,
                          bantuan: 'Minimal 6 karakter',
                          akhiran: IconButton(
                            icon: Icon(sembunyikan ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: SiapWarna.teksAbu),
                            onPressed: () => setState(() => sembunyikan = !sembunyikan),
                          ),
                        ),
                        obscureText: sembunyikan,
                        enabled: !isProcessing,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: SiapWarna.indigoMuda, borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Role / Posisi',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: SiapWarna.teks)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              decoration: siapInput(ikon: Icons.work_outline),
                              value: selectedRole,
                              items: const [
                                DropdownMenuItem(value: 'guru', child: Text('Guru')),
                                DropdownMenuItem(value: 'admin', child: Text('Admin')),
                              ],
                              onChanged: isProcessing ? null : (val) => setState(() => selectedRole = val!),
                            ),
                            if (selectedRole == 'guru') ...[
                              const SizedBox(height: 10),
                              TextField(
                                controller: specialtyController,
                                decoration: siapInput(label: 'Guru Mapel Apa?', ikon: Icons.menu_book_outlined),
                                enabled: !isProcessing,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: siapTombol(SiapWarna.indigo, tinggi: 54),
                        onPressed: isProcessing ? null : () async {
                          if (nameController.text.isNotEmpty &&
                              nipController.text.isNotEmpty &&
                              emailController.text.isNotEmpty &&
                              passwordController.text.length >= 6) {

                            setState(() => isProcessing = true);

                            try {
                              final String newUid = await _registerAuthUser(
                                emailController.text.trim(),
                                passwordController.text.trim(),
                              ) ?? '';

                              await FirebaseFirestore.instance.collection('users').doc(newUid).set({
                                'id': newUid,
                                'nip': nipController.text.trim(),
                                'name': nameController.text.trim(),
                                'email': emailController.text.trim(),
                                'role': selectedRole,
                                'specialty': selectedRole == 'guru' ? specialtyController.text.trim() : null,
                                'createdAt': FieldValue.serverTimestamp(),
                              });

                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Staff berhasil didaftarkan!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              setState(() => isProcessing = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
                                );
                              }
                            }
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Form tidak lengkap! Pastikan NIP terisi.'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                        child: isProcessing
                            ? const SizedBox(
                                width: 22, height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                              )
                            : const Text('Simpan'),
                      ),
                      if (!isProcessing) ...[
                        const SizedBox(height: 4),
                        siapTombolBatal(context),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }
        );
      },
    );
  }

  Future<void> _hapusAkun(String uid, String nama) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.delete_outline,
      warna: SiapWarna.merah,
      judul: 'Hapus Akun?',
      isiWidget: Text.rich(TextSpan(children: [
        const TextSpan(text: 'Yakin ingin mencabut akses untuk '),
        TextSpan(text: nama, style: const TextStyle(fontWeight: FontWeight.w800)),
        const TextSpan(text: '? Mereka tidak akan bisa login lagi ke dalam aplikasi setelah ini.'),
      ])),
      labelOk: 'Ya, Hapus',
    );
    if (!ok) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akses akun berhasil dicabut!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _chip(String label, String nilai) {
    final aktif = _filterPeran == nilai;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: aktif,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filterPeran = nilai),
        selectedColor: SiapWarna.indigo,
        backgroundColor: Colors.white,
        side: BorderSide(color: aktif ? SiapWarna.indigo : SiapWarna.garis),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        labelStyle: TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: aktif ? Colors.white : SiapWarna.teks,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uidSaya = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      appBar: siapAppBar('Manajemen Pengguna'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SiapWarna.indigo,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onPressed: () => _showAddStaffDialog(context),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Tambah Staff', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const SiapKosong(ikon: Icons.people_outline, judul: 'Belum ada data Guru atau Admin.');
          }

          final staffOnly = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final role = (data['role'] ?? '').toString().toLowerCase();
            return role != 'siswa' && role != 'developer';
          }).toList();

          if (staffOnly.isEmpty) {
            return const SiapKosong(ikon: Icons.people_outline, judul: 'Belum ada data Guru atau Admin.');
          }

          final kunci = _cari.trim().toLowerCase();
          final tampil = staffOnly.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final role = (data['role'] ?? 'guru').toString().toLowerCase();
            if (_filterPeran != 'semua' && role != _filterPeran) return false;
            if (kunci.isEmpty) return true;
            final nama = (data['name'] ?? '').toString().toLowerCase();
            final email = (data['email'] ?? '').toString().toLowerCase();
            return nama.contains(kunci) || email.contains(kunci);
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            children: [
              TextField(
                decoration: siapInput(hint: 'Cari nama atau email', ikon: Icons.search),
                onChanged: (v) => setState(() => _cari = v),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [_chip('Semua', 'semua'), _chip('Guru', 'guru'), _chip('Admin', 'admin')]),
              ),
              const SizedBox(height: 12),
              Text('${tampil.length} pengguna',
                  style: const TextStyle(fontSize: 15, color: SiapWarna.teksAbu, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              if (tampil.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Text('Tidak ada pengguna yang cocok.',
                      textAlign: TextAlign.center, style: TextStyle(color: SiapWarna.teksAbu, fontSize: 15)),
                ),
              ...tampil.map((doc) {
                final data = doc.data() as Map<String, dynamic>;

                final String uid = doc.id;
                final String name = data['name'] ?? 'Tanpa Nama';
                final String email = data['email'] ?? 'Tidak ada email';
                final String role = (data['role'] ?? 'guru').toString().toLowerCase();
                final bool isGuru = role == 'guru';
                final Color warnaPeran = isGuru ? SiapWarna.hijau : SiapWarna.oranye;
                // Akun yang sedang dipakai tidak bisa dihapus dari sini
                final bool akunSendiri = uid == uidSaya;

                return SiapKartu(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(
                    children: [
                      SiapAvatar(nama: name, warna: Colors.white, latar: warnaPeran, ukuran: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: SiapWarna.teks)),
                            const SizedBox(height: 2),
                            Text(email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SiapPil(
                        teks: role.toUpperCase(),
                        warna: warnaPeran,
                        latar: isGuru ? SiapWarna.hijauMuda : SiapWarna.oranyeMuda,
                        ukuranHuruf: 12,
                      ),
                      const SizedBox(width: 10),
                      if (akunSendiri)
                        const Tooltip(
                          message: 'Akun Anda sendiri',
                          child: SizedBox(
                            width: 40,
                            child: Icon(Icons.verified_user_outlined, color: SiapWarna.teksAbu, size: 22),
                          ),
                        )
                      else
                        SiapTombolIkon(
                          ikon: Icons.delete_outline,
                          tooltip: 'Hapus Akses Login',
                          onPressed: () => _hapusAkun(uid, name),
                        ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
