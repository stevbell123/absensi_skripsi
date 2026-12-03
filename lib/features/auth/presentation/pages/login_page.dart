import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // <--- TAMBAHAN UNTUK DATABASE TIKET BANTUAN

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/siap_ui.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../providers/auth_providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _sembunyikanPassword = true;

  /// Pesan gagal masuk, ditampilkan di bawah kolom password (desain Figma hal. 2).
  String? _pesanGagal;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _pesanGagal = null);

    await ref.read(loginControllerProvider.notifier).login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (!mounted) return;
    final state = ref.read(loginControllerProvider);
    if (state.hasError) {
      final error = state.error;
      final message = error is AuthFailure ? error.message : 'Terjadi kesalahan. Coba lagi.';
      setState(() => _pesanGagal = message);
    }
    // Kalau sukses, GoRouter redirect otomatis pindah ke home sesuai role
    // begitu authStateChangesProvider emit user baru — tidak perlu navigasi manual.
  }

  // ==========================================================
  // FUNGSI UNTUK MENGIRIM LAPORAN BANTUAN KE ADMIN
  // ==========================================================
  Future<void> _showHelpdeskDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final idController = TextEditingController(); // Untuk NIS / NIP
    final messageController = TextEditingController();
    bool isLoading = false;

    await showDialog(
      context: context,
      barrierDismissible: false, // User tidak bisa asal klik di luar untuk menutup (harus via tombol Batal)
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: siapJudulDialog('Pusat Bantuan', ikon: Icons.support_agent),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Lupa password atau email tidak aktif? Kirim laporan ke Admin untuk di-reset.',
                      style: TextStyle(fontSize: 14, color: SiapWarna.teksAbu, height: 1.4)),
                  const SizedBox(height: 16),
                  TextField(controller: nameController, decoration: siapInput(label: 'Nama Lengkap', ikon: Icons.person_outline)),
                  const SizedBox(height: 12),
                  TextField(controller: idController, decoration: siapInput(label: 'NIS (Siswa) / NIP (Guru)', ikon: Icons.badge_outlined)),
                  const SizedBox(height: 12),
                  TextField(controller: messageController, maxLines: 3, decoration: siapInput(label: 'Pesan / Keluhan')),
                ],
              ),
            ),
            actions: [
              siapTombolBatal(context),
              ElevatedButton(
                style: siapTombol(SiapWarna.indigo, tinggi: 48),
                onPressed: isLoading ? null : () async {
                  if (nameController.text.isEmpty || idController.text.isEmpty || messageController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Harap isi semua data!'), backgroundColor: Colors.red));
                    return;
                  }

                  setState(() => isLoading = true);
                  try {
                    // Menyimpan data laporan ke tabel 'laporan_bantuan'
                    await FirebaseFirestore.instance.collection('laporan_bantuan').add({
                      'nama': nameController.text.trim(),
                      'nomor_induk': idController.text.trim(),
                      'pesan': messageController.text.trim(),
                      'status': 'Menunggu', // Status default saat baru dikirim
                      'tanggal': FieldValue.serverTimestamp(),
                    });

                    if (context.mounted) {
                      Navigator.pop(context); // Tutup dialog
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Laporan berhasil dikirim ke Admin!'), backgroundColor: Colors.green));
                    }
                  } catch (e) {
                    setState(() => isLoading = false);
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
                  }
                },
                child: isLoading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Kirim Laporan'),
              ),
            ],
          );
        }
      ),
    );
  }

  // ==========================================================
  // TAMPILAN
  // ==========================================================
  Widget _header(BuildContext context) {
    final atas = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: atas + 268,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipPath(
            clipper: _LengkungBawah(),
            child: Container(
              height: atas + 228,
              color: SiapWarna.latarHeader,
              padding: EdgeInsets.only(top: atas + 12),
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400, maxHeight: 190),
                child: Image.asset('assets/images/login_ilustrasi.png', fit: BoxFit.contain),
              ),
            ),
          ),
          // Logo Edunara di tengah, menumpang di lengkung header
          Positioned(
            left: 0,
            right: 0,
            top: atas + 180,
            child: Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: siapBayangan),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image(image: AssetImage('assets/images/edunara_logo.png'), width: 42, height: 42),
                    SizedBox(height: 1),
                    Text(AppConstants.appName,
                        style: TextStyle(color: SiapWarna.indigo, fontWeight: FontWeight.w800, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginControllerProvider);
    final isLoading = loginState.isLoading;
    final gagal = _pesanGagal != null;

    return Scaffold(
      backgroundColor: SiapWarna.latar,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _header(context),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Halo, Bapak/Ibu Guru',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: SiapWarna.teks),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Selamat datang di ${AppConstants.appName}. Silakan masuk.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, color: SiapWarna.teksAbu),
                        ),
                        const SizedBox(height: 20),

                        // ---------- Kartu form masuk ----------
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: siapBayangan,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: siapInput(hint: 'Email', ikon: Icons.mail_outline),
                                onChanged: (_) {
                                  if (_pesanGagal != null) setState(() => _pesanGagal = null);
                                },
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Email wajib diisi';
                                  }
                                  if (!value.contains('@')) return 'Format email tidak valid';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _sembunyikanPassword,
                                decoration: siapInput(
                                  hint: 'Password',
                                  ikon: Icons.lock_outline,
                                  akhiran: IconButton(
                                    tooltip: _sembunyikanPassword ? 'Tampilkan password' : 'Sembunyikan password',
                                    icon: Icon(_sembunyikanPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                        color: SiapWarna.teksAbu),
                                    onPressed: () => setState(() => _sembunyikanPassword = !_sembunyikanPassword),
                                  ),
                                ).copyWith(
                                  fillColor: gagal ? SiapWarna.merahMuda.withValues(alpha: 0.5) : Colors.white,
                                  enabledBorder: gagal
                                      ? OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(color: SiapWarna.merah, width: 1.4))
                                      : null,
                                ),
                                onChanged: (_) {
                                  if (_pesanGagal != null) setState(() => _pesanGagal = null);
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'Password wajib diisi';
                                  return null;
                                },
                              ),
                              if (gagal) ...[
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.error_outline, color: SiapWarna.merah, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(_pesanGagal!,
                                          style: const TextStyle(color: SiapWarna.merah, fontSize: 14, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 18),
                              ElevatedButton(
                                style: siapTombol(SiapWarna.indigo, tinggi: 54),
                                onPressed: isLoading ? null : _submit,
                                child: isLoading
                                    ? const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                                          ),
                                          SizedBox(width: 12),
                                          Text('Memproses...'),
                                        ],
                                      )
                                    : const Text('Masuk'),
                              ),
                              const SizedBox(height: 12),
                              // TOMBOL PUSAT BANTUAN
                              OutlinedButton.icon(
                                style: siapTombolGaris(SiapWarna.indigo, tinggi: 50).copyWith(
                                  shape: const WidgetStatePropertyAll(StadiumBorder()),
                                  textStyle: const WidgetStatePropertyAll(
                                      TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 15)),
                                ),
                                onPressed: () => _showHelpdeskDialog(context),
                                icon: const Icon(Icons.help_outline, size: 20),
                                label: const Text('Butuh bantuan? Hubungi admin'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ---------- Catatan akun ----------
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: SiapWarna.kuningMuda,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFFE0A3)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline, color: Color(0xFFB45309), size: 22),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Akun dibuat oleh admin sekolah. Hubungi admin jika belum punya akun.',
                                  style: TextStyle(fontSize: 14, color: SiapWarna.teks, height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'SDN 116897 Hapoltakan Nauli',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: SiapWarna.teksAbu),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bentuk bawah header Login: melengkung ke bawah di tengah.
class _LengkungBawah extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 36)
      ..quadraticBezierTo(size.width / 2, size.height + 20, size.width, size.height - 36)
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
