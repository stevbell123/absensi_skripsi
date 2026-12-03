// =========================================================================
// LOGO EDUNARA (digambar dengan kode, tanpa berkas gambar)
// =========================================================================
// Huruf "E" di dalam bingkai pindai wajah (empat siku seperti bingkai kamera)
// dengan garis pindai tipis di tengah. Sejak 30 Nov 2026 logo resmi memakai
// gambar assets/images/edunara_logo.png; widget ini disimpan sebagai cadangan.
// gambarBingkaiPindai() masih dipakai animasi layar pembuka.
// =========================================================================

import 'package:flutter/material.dart';

class EdunaraLogo extends StatelessWidget {
  final double size;
  final Color warna;
  final bool denganBingkai;

  const EdunaraLogo({
    super.key,
    this.size = 96,
    this.warna = Colors.white,
    this.denganBingkai = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LogoPainter(warna, denganBingkai),
        child: Center(
          child: Text(
            'E',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w800,
              fontSize: size * 0.5,
              height: 1,
              color: warna,
            ),
          ),
        ),
      ),
    );
  }
}

/// Empat siku bingkai pindai di dalam kotak [ukuran], dipakai logo dan animasi pembuka.
void gambarBingkaiPindai(Canvas canvas, Size ukuran, Paint cat) {
  final w = ukuran.width, h = ukuran.height;
  final p = w * 0.08; // jarak siku dari tepi
  final l = w * 0.24; // panjang lengan siku
  final siku = [
    [Offset(p, p + l), Offset(p, p), Offset(p + l, p)],
    [Offset(w - p - l, p), Offset(w - p, p), Offset(w - p, p + l)],
    [Offset(w - p, h - p - l), Offset(w - p, h - p), Offset(w - p - l, h - p)],
    [Offset(p + l, h - p), Offset(p, h - p), Offset(p, h - p - l)],
  ];
  for (final s in siku) {
    canvas.drawPath(
      Path()
        ..moveTo(s[0].dx, s[0].dy)
        ..lineTo(s[1].dx, s[1].dy)
        ..lineTo(s[2].dx, s[2].dy),
      cat,
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color warna;
  final bool denganBingkai;
  _LogoPainter(this.warna, this.denganBingkai);

  @override
  void paint(Canvas canvas, Size size) {
    if (denganBingkai) {
      gambarBingkaiPindai(
        canvas,
        size,
        Paint()
          ..color = warna
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.05
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    // Garis pindai tipis di belakang huruf
    final y = size.height / 2;
    canvas.drawLine(
      Offset(size.width * 0.18, y),
      Offset(size.width * 0.82, y),
      Paint()
        ..color = warna.withValues(alpha: 0.3)
        ..strokeWidth = size.width * 0.025
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.warna != warna || old.denganBingkai != denganBingkai;
}
