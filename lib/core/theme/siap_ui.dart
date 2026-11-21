import 'package:flutter/material.dart';

// ============================================================================
// KOMPONEN TAMPILAN SIAP (desain Figma "Skripsi UI", 13 Nov 2026)
// ----------------------------------------------------------------------------
// Hanya tampilan: warna, kartu, label status, keadaan kosong, dialog konfirmasi,
// dan gaya kolom isian. Tidak ada logika data di berkas ini.
// ============================================================================

class SiapWarna {
  SiapWarna._();

  static const indigo = Color(0xFF3F51B5);
  static const indigoTua = Color(0xFF303F9F);
  static const indigoMuda = Color(0xFFE8EAF6);
  static const indigoGaris = Color(0xFFC5CAE9);

  /// Latar halaman (lavender sangat muda).
  static const latar = Color(0xFFF7F7FC);

  /// Latar header halaman Login (sama dengan latar ilustrasi).
  static const latarHeader = Color(0xFFE8E9F6);

  static const teks = Color(0xFF1F2937);
  static const teksAbu = Color(0xFF6B7280);
  static const garis = Color(0xFFE5E7EB);
  static const abuMuda = Color(0xFFF1F1F6);

  static const hijau = Color(0xFF2E7D32);
  static const hijauMuda = Color(0xFFE8F5E9);
  static const oranye = Color(0xFFF57C00);
  static const oranyeMuda = Color(0xFFFFF3E0);
  static const merah = Color(0xFFD32F2F);
  static const merahMuda = Color(0xFFFFEBEE);
  static const biru = Color(0xFF1E88E5);
  static const biruMuda = Color(0xFFE3F2FD);
  static const kuning = Color(0xFFE6A100);
  static const kuningMuda = Color(0xFFFFF8E1);
}

/// Bayangan lembut untuk kartu putih.
const List<BoxShadow> siapBayangan = [
  BoxShadow(color: Color(0x12303F9F), blurRadius: 16, offset: Offset(0, 4)),
];

/// Nama siswa ditampilkan rapi ("ADRIAN PRADIPTA" -> "Adrian Pradipta").
/// Hanya untuk tampilan; data aslinya tidak diubah.
String siapNamaRapi(String nama) {
  return nama
      .trim()
      .split(RegExp(r'\s+'))
      .where((k) => k.isNotEmpty)
      .map((k) => k[0].toUpperCase() + k.substring(1).toLowerCase())
      .join(' ');
}

/// Nama mapel ditampilkan rapi: singkatan pendek huruf besar ("pkn" -> "PKN"),
/// selain itu huruf awal besar ("matematika" -> "Matematika"). Data aslinya tidak diubah.
String siapNamaMapel(String mapel) {
  final t = mapel.trim();
  if (t.isEmpty) return t;
  if (!t.contains(' ') && t.length <= 4) return t.toUpperCase();
  return siapNamaRapi(t);
}

/// Huruf awal untuk avatar.
String siapInisial(String nama) {
  final t = nama.trim();
  return t.isEmpty ? '?' : t[0].toUpperCase();
}

/// Kartu putih membulat dengan bayangan lembut.
class SiapKartu extends StatelessWidget {
  const SiapKartu({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 12),
    this.onTap,
    this.warna = Colors.white,
    this.garisTepi,
    this.garisKiri,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color warna;

  /// Garis tepi di sekeliling kartu (mis. kartu semester aktif).
  final Color? garisTepi;

  /// Garis tebal di sisi kiri kartu (mis. status laporan).
  final Color? garisKiri;

  @override
  Widget build(BuildContext context) {
    Widget isi = Padding(padding: padding, child: child);
    if (garisKiri != null) {
      isi = Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: garisKiri!, width: 5))),
        child: isi,
      );
    }
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(18),
        boxShadow: siapBayangan,
        border: garisTepi != null ? Border.all(color: garisTepi!, width: 1.5) : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(onTap: onTap, child: isi),
        ),
      ),
    );
  }
}

/// Label status berbentuk pil (mis. "Aktif", "Menunggu", "GURU").
class SiapPil extends StatelessWidget {
  const SiapPil({
    super.key,
    required this.teks,
    required this.warna,
    required this.latar,
    this.ikon,
    this.ukuranHuruf = 13,
  });

  final String teks;
  final Color warna;
  final Color latar;
  final IconData? ikon;
  final double ukuranHuruf;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: ukuranHuruf + 3, color: warna),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              teks,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: warna, fontWeight: FontWeight.w700, fontSize: ukuranHuruf),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon di dalam kotak membulat berwarna lembut.
class SiapIkonKotak extends StatelessWidget {
  const SiapIkonKotak({
    super.key,
    required this.ikon,
    this.warna = SiapWarna.indigo,
    this.latar = SiapWarna.indigoMuda,
    this.ukuran = 44,
    this.bulat = false,
  });

  final IconData ikon;
  final Color warna;
  final Color latar;
  final double ukuran;
  final bool bulat;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: latar,
        shape: bulat ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: bulat ? null : BorderRadius.circular(ukuran * 0.3),
      ),
      child: Icon(ikon, color: warna, size: ukuran * 0.5),
    );
  }
}

/// Avatar lingkaran berisi huruf awal.
class SiapAvatar extends StatelessWidget {
  const SiapAvatar({
    super.key,
    required this.nama,
    this.warna = SiapWarna.indigo,
    this.latar = SiapWarna.indigoMuda,
    this.ukuran = 44,
  });

  final String nama;
  final Color warna;
  final Color latar;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
      child: Text(
        siapInisial(nama),
        style: TextStyle(color: warna, fontWeight: FontWeight.w800, fontSize: ukuran * 0.42),
      ),
    );
  }
}

/// Tampilan saat daftar masih kosong: ikon dalam lingkaran + judul + keterangan.
class SiapKosong extends StatelessWidget {
  const SiapKosong({super.key, required this.ikon, required this.judul, this.keterangan});

  final IconData ikon;
  final String judul;
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, batas) {
      final isi = Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SiapIkonKotak(ikon: ikon, ukuran: 88, bulat: true),
            const SizedBox(height: 20),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SiapWarna.teks),
            ),
            if (keterangan != null) ...[
              const SizedBox(height: 8),
              Text(
                keterangan!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu, height: 1.4),
              ),
            ],
          ],
        ),
      );
      // Di dalam daftar yang bisa di-scroll (tinggi tak terbatas): tampil apa adanya.
      // Di ruang setinggi layar: ditengahkan dan bisa di-scroll bila layar pendek.
      if (!batas.hasBoundedHeight) return Center(child: isi);
      return Center(child: SingleChildScrollView(child: isi));
    });
  }
}

/// Judul bagian (mis. "Pantauan Jadwal Kelas", "Riwayat Semester").
class SiapJudulBagian extends StatelessWidget {
  const SiapJudulBagian(this.teks, {super.key, this.keterangan});

  final String teks;
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(teks, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
        if (keterangan != null) ...[
          const SizedBox(height: 4),
          Text(keterangan!, style: const TextStyle(fontSize: 14, color: SiapWarna.teksAbu)),
        ],
      ],
    );
  }
}

/// App bar indigo untuk halaman turunan (judul putih + subjudul opsional).
PreferredSizeWidget siapAppBar(
  String judul, {
  String? subjudul,
  PreferredSizeWidget? bawah,
  List<Widget>? aksi,
}) {
  return AppBar(
    backgroundColor: SiapWarna.indigo,
    foregroundColor: Colors.white,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleSpacing: 4,
    actions: aksi,
    bottom: bawah,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(judul,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: Colors.white)),
        if (subjudul != null)
          Text(subjudul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

/// Gaya kolom isian: putih, sudut membulat, ikon di kiri.
InputDecoration siapInput({String? label, String? hint, IconData? ikon, Widget? akhiran, String? bantuan}) {
  OutlineInputBorder tepi(Color c, [double w = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: bantuan,
    helperMaxLines: 2,
    filled: true,
    fillColor: Colors.white,
    prefixIcon: ikon != null ? Icon(ikon, color: SiapWarna.teksAbu) : null,
    suffixIcon: akhiran,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: tepi(SiapWarna.garis),
    enabledBorder: tepi(SiapWarna.garis),
    focusedBorder: tepi(SiapWarna.indigo, 1.6),
    errorBorder: tepi(SiapWarna.merah),
    focusedErrorBorder: tepi(SiapWarna.merah, 1.6),
    disabledBorder: tepi(SiapWarna.garis),
  );
}

/// Gaya tombol berisi warna (utama/bahaya/sukses).
ButtonStyle siapTombol(Color warna, {Color teks = Colors.white, double tinggi = 52}) {
  return ElevatedButton.styleFrom(
    backgroundColor: warna,
    foregroundColor: teks,
    disabledBackgroundColor: warna.withValues(alpha: 0.55),
    disabledForegroundColor: teks,
    elevation: 0,
    minimumSize: Size(0, tinggi),
    padding: const EdgeInsets.symmetric(horizontal: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 16),
  );
}

/// Gaya tombol garis tepi (mis. "Keluar Aplikasi", "Import Data Siswa").
ButtonStyle siapTombolGaris(Color warna, {double tinggi = 52}) {
  return OutlinedButton.styleFrom(
    foregroundColor: warna,
    side: BorderSide(color: warna, width: 1.6),
    minimumSize: Size(0, tinggi),
    padding: const EdgeInsets.symmetric(horizontal: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 16),
  );
}

/// Tombol ikon kecil bergaris (mis. hapus), dibuat kecil agar tidak mudah salah pencet.
class SiapTombolIkon extends StatelessWidget {
  const SiapTombolIkon({
    super.key,
    required this.ikon,
    required this.onPressed,
    this.warna = SiapWarna.merah,
    this.latar,
    this.tooltip,
    this.ukuran = 40,
  });

  final IconData ikon;
  final VoidCallback? onPressed;
  final Color warna;
  final Color? latar;
  final String? tooltip;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final tombol = Material(
      color: latar ?? Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: latar == null ? BorderSide(color: warna.withValues(alpha: 0.35), width: 1.4) : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: SizedBox(width: ukuran, height: ukuran, child: Icon(ikon, color: warna, size: ukuran * 0.52)),
      ),
    );
    return tooltip == null ? tombol : Tooltip(message: tooltip!, child: tombol);
  }
}

/// Pegangan kecil di atas bottom sheet.
class SiapPegangan extends StatelessWidget {
  const SiapPegangan({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 5,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(color: SiapWarna.garis, borderRadius: BorderRadius.circular(4)),
      ),
    );
  }
}

/// Bentuk bottom sheet SIAP (sudut atas membulat).
const siapBentukSheet = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
);

/// Dialog konfirmasi: ikon dalam lingkaran berwarna, judul, isi, tombol Batal + tombol aksi.
/// Mengembalikan true bila tombol aksi ditekan.
Future<bool> siapKonfirmasi(
  BuildContext context, {
  required IconData ikon,
  required Color warna,
  required String judul,
  String? isi,
  Widget? isiWidget,
  required String labelOk,
  String labelBatal = 'Batal',
  bool bisaDitutup = true,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    barrierDismissible: bisaDitutup,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SiapIkonKotak(ikon: ikon, warna: warna, latar: warna.withValues(alpha: 0.12), ukuran: 56, bulat: true),
            const SizedBox(height: 16),
            Text(judul, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: SiapWarna.teks)),
            const SizedBox(height: 10),
            if (isiWidget != null)
              DefaultTextStyle.merge(
                style: const TextStyle(fontSize: 15, color: SiapWarna.teks, height: 1.45),
                child: isiWidget,
              )
            else if (isi != null)
              Text(isi, style: const TextStyle(fontSize: 15, color: SiapWarna.teks, height: 1.45)),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    foregroundColor: SiapWarna.teksAbu,
                    minimumSize: const Size(0, 48),
                    textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  child: Text(labelBatal),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: siapTombol(warna, tinggi: 48),
                  child: Text(labelOk),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return hasil ?? false;
}

/// Tombol aksi standar untuk AlertDialog formulir (Batal abu + aksi berwarna).
Widget siapTombolBatal(BuildContext context, {VoidCallback? onPressed, String label = 'Batal'}) {
  return TextButton(
    onPressed: onPressed ?? () => Navigator.pop(context),
    style: TextButton.styleFrom(
      foregroundColor: SiapWarna.teksAbu,
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 16),
    ),
    child: Text(label),
  );
}

/// Judul dialog formulir yang seragam.
Widget siapJudulDialog(String teks, {IconData? ikon}) {
  return Row(
    children: [
      if (ikon != null) ...[
        Icon(ikon, color: SiapWarna.indigo),
        const SizedBox(width: 10),
      ],
      Expanded(
        child: Text(teks, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: SiapWarna.teks)),
      ),
    ],
  );
}

/// Format jam dari data ("08:00") menjadi gaya Indonesia ("08.00").
String siapJam(dynamic jam) => (jam ?? '').toString().trim().replaceAll(':', '.');
