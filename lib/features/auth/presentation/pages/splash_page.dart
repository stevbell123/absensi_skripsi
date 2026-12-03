// =========================================================================
// LAYAR PEMBUKA: ANIMASI "PINDAI WAJAH → EDUNARA" (± 1,8 detik)
// =========================================================================
// 1. Garis wajah tergambar  2. Bingkai kamera + garis pindai turun
// 3. Centang hijau (wajah dikenali)  4. Logo Edunara (assets/images/edunara_logo.png) muncul
// dalam kartu putih, huruf "Edunara" muncul satu per satu.
// Tahap 1–3 digambar dengan kode (tanpa video/GIF/Lottie). Ketuk layar untuk melewati.
// Router baru berpindah ke Login/Beranda setelah [splashSelesaiProvider] bernilai
// true DAN pengecekan login selesai; bila login lebih lama, logo berdenyut pelan.
// Tidak menyentuh pipeline pengenalan wajah maupun log penelitian.
// =========================================================================

import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/edunara_logo.dart';
import '../../../../core/theme/siap_ui.dart';

/// true setelah animasi pembuka selesai (atau dilewati). Dibaca oleh router.
final splashSelesaiProvider = StateProvider<bool>((ref) => false);

const _durasi = Duration(milliseconds: 1800);
const _ukuranLogo = 150.0;
const _warnaPindai = Color(0xFF80DEEA);
const _warnaCentang = Color(0xFF43A047);
const _logo = AssetImage('assets/images/edunara_logo.png');

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _durasi);
  late final AnimationController _denyut =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _selesai();
    });
    _c.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Logo dimuat lebih dulu agar tidak berkedip saat muncul di akhir animasi
    precacheImage(_logo, context);
    // Pengguna yang mematikan animasi di pengaturan HP langsung melihat keadaan akhir
    if (MediaQuery.of(context).disableAnimations && _c.value < 1) _c.value = 1;
  }

  void _selesai() {
    // Ditunda ke setelah frame: status bisa selesai di tengah build (animasi HP dimatikan)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(splashSelesaiProvider.notifier).state = true;
      // Bila login masih dicek, logo berdenyut sampai router berpindah halaman
      _denyut.repeat(reverse: true);
    });
  }

  void _lewati() {
    if (_c.isAnimating) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    _denyut.dispose();
    super.dispose();
  }

  /// Kemajuan 0..1 pada selang [a, b] dari animasi utama
  double _iv(double a, double b, [Curve kurva = Curves.easeOut]) =>
      kurva.transform(((_c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _lewati,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [SiapWarna.indigo, SiapWarna.indigoTua],
            ),
          ),
          child: AnimatedBuilder(
            animation: Listenable.merge([_c, _denyut]),
            builder: (context, _) {
              final masukE = _iv(0.76, 0.88, Curves.easeOutBack);
              final denyut = 1 + 0.04 * Curves.easeInOut.transform(_denyut.value);
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: denyut,
                    child: SizedBox(
                      width: _ukuranLogo,
                      height: _ukuranLogo,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: const Size.square(_ukuranLogo),
                            painter: _PindaiPainter(
                              wajah: _iv(0.0, 0.28),
                              wajahHilang: _iv(0.56, 0.66),
                              bingkai: _iv(0.15, 0.35, Curves.easeOutBack),
                              bingkaiHilang: _iv(0.76, 0.84),
                              pindai: _iv(0.30, 0.58, Curves.easeInOut),
                              pindaiTampak: _iv(0.30, 0.34) * (1 - _iv(0.54, 0.58)),
                              lingkaran: _iv(0.56, 0.70, Curves.elasticOut),
                              centang: _iv(0.62, 0.72),
                              centangHilang: _iv(0.74, 0.82),
                            ),
                          ),
                          Opacity(
                            opacity: masukE.clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: 0.6 + 0.4 * masukE,
                              child: Container(
                                width: _ukuranLogo,
                                height: _ukuranLogo,
                                padding: const EdgeInsets.all(_ukuranLogo * 0.06),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(_ukuranLogo * 0.22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.18),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const Image(image: _logo, fit: BoxFit.contain),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _namaBertahap(AppConstants.appName),
                  const SizedBox(height: 6),
                  Opacity(
                    opacity: _iv(0.90, 1.0),
                    child: Text(
                      AppConstants.appFullName,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Huruf nama aplikasi muncul satu per satu sambil naik sedikit
  Widget _namaBertahap(String nama) {
    final huruf = nama.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < huruf.length; i++)
          Builder(builder: (_) {
            final mulai = 0.80 + i * 0.12 / huruf.length;
            final t = _iv(mulai, mulai + 0.08);
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - t)),
                child: Text(
                  huruf[i],
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    fontSize: 32,
                    letterSpacing: 1.5,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Menggambar wajah, bingkai pindai, garis pindai, dan centang sesuai kemajuan tiap tahap
class _PindaiPainter extends CustomPainter {
  final double wajah, wajahHilang, bingkai, bingkaiHilang, pindai, pindaiTampak, lingkaran, centang,
      centangHilang;

  _PindaiPainter({
    required this.wajah,
    required this.wajahHilang,
    required this.bingkai,
    required this.bingkaiHilang,
    required this.pindai,
    required this.pindaiTampak,
    required this.lingkaran,
    required this.centang,
    required this.centangHilang,
  });

  Paint _garis(Color warna, double tebal) => Paint()
    ..color = warna
    ..style = PaintingStyle.stroke
    ..strokeWidth = tebal
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Gambar [path] sebagian, sepanjang [kemajuan] dari panjang totalnya
  void _gambarSebagian(Canvas canvas, Path path, double kemajuan, Paint cat) {
    if (kemajuan <= 0) return;
    final daftar = path.computeMetrics().toList();
    final total = daftar.fold<double>(0, (s, m) => s + m.length);
    var sisa = total * kemajuan.clamp(0.0, 1.0);
    for (final PathMetric m in daftar) {
      if (sisa <= 0) break;
      canvas.drawPath(m.extractPath(0, sisa.clamp(0.0, m.length)), cat);
      sisa -= m.length;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;

    // 1. Garis wajah (kepala, mata, senyum)
    final tampakWajah = 1 - wajahHilang;
    if (wajah > 0 && tampakWajah > 0) {
      final wajahPath = Path()
        ..addOval(Rect.fromCenter(center: Offset(s / 2, s / 2), width: s * 0.44, height: s * 0.54))
        ..addOval(Rect.fromCircle(center: Offset(s * 0.42, s * 0.45), radius: s * 0.022))
        ..addOval(Rect.fromCircle(center: Offset(s * 0.58, s * 0.45), radius: s * 0.022))
        ..addArc(Rect.fromCenter(center: Offset(s / 2, s * 0.57), width: s * 0.2, height: s * 0.12),
            0.15 * 3.14159, 0.7 * 3.14159);
      _gambarSebagian(canvas, wajahPath, wajah,
          _garis(Colors.white.withValues(alpha: 0.9 * tampakWajah), s * 0.022));
    }

    // 2. Bingkai pindai: mengecil dari 1,25× ke ukuran logo sambil muncul,
    //    lalu memudar saat kartu logo (yang punya bingkainya sendiri) muncul
    final tampakBingkai = bingkai.clamp(0.0, 1.0) * (1 - bingkaiHilang);
    if (bingkai > 0 && tampakBingkai > 0) {
      final skala = 1.25 - 0.25 * bingkai;
      canvas.save();
      canvas.translate(s / 2, s / 2);
      canvas.scale(skala);
      canvas.translate(-s / 2, -s / 2);
      gambarBingkaiPindai(
          canvas, size, _garis(Colors.white.withValues(alpha: tampakBingkai), s * 0.05));
      canvas.restore();
    }

    // 3. Garis pindai bercahaya turun dari atas ke bawah
    if (pindaiTampak > 0) {
      final y = s * (0.14 + 0.72 * pindai);
      final cahaya = Rect.fromLTRB(s * 0.14, y - s * 0.12, s * 0.86, y);
      canvas.drawRect(
        cahaya,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_warnaPindai.withValues(alpha: 0), _warnaPindai.withValues(alpha: 0.35 * pindaiTampak)],
          ).createShader(cahaya),
      );
      canvas.drawLine(Offset(s * 0.14, y), Offset(s * 0.86, y),
          _garis(_warnaPindai.withValues(alpha: pindaiTampak), s * 0.018));
    }

    // 4. Lingkaran hijau + centang (wajah dikenali)
    final tampakCentang = 1 - centangHilang;
    if (lingkaran > 0 && tampakCentang > 0) {
      canvas.drawCircle(Offset(s / 2, s / 2), s * 0.2 * lingkaran,
          Paint()..color = _warnaCentang.withValues(alpha: tampakCentang));
      final centangPath = Path()
        ..moveTo(s * 0.41, s * 0.505)
        ..lineTo(s * 0.475, s * 0.565)
        ..lineTo(s * 0.595, s * 0.445);
      _gambarSebagian(canvas, centangPath, centang,
          _garis(Colors.white.withValues(alpha: tampakCentang), s * 0.035));
    }
  }

  @override
  bool shouldRepaint(_PindaiPainter o) =>
      o.wajah != wajah ||
      o.wajahHilang != wajahHilang ||
      o.bingkai != bingkai ||
      o.bingkaiHilang != bingkaiHilang ||
      o.pindai != pindai ||
      o.pindaiTampak != pindaiTampak ||
      o.lingkaran != lingkaran ||
      o.centang != centang ||
      o.centangHilang != centangHilang;
}
