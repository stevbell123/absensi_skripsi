import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import '../../attendance/widgets/pdf_viewer_screen.dart';

// Pastikan path ini sesuai dengan lokasi AppConstants di project Anda
import '../../../../core/constants/app_constants.dart';
import 'package:intl/intl.dart'
;import '../../../core/theme/siap_ui.dart';

class ModuleDetailView extends StatefulWidget {
  final String level;
  final bool isAdmin; 
  const ModuleDetailView({super.key, required this.level, required this.isAdmin});

  @override
  State<ModuleDetailView> createState() => _ModuleDetailViewState();
}

class _ModuleDetailViewState extends State<ModuleDetailView> {
  bool _isUploading = false;

  // =======================================================
  // FUNGSI 1: UPLOAD FILE KE CLOUDINARY
  // PERUBAHAN: Sekarang mengembalikan Map berisi URL dan Nama Cloud
  // =======================================================
  Future<Map<String, String>?> _uploadToCloudinary(File file) async {
    final List<Map<String, String>> cloudinaryAccounts = [
      {
        'cloudName': AppConstants.cloudName1,    
        'uploadPreset': AppConstants.uploadPreset1,
      },
      {
        'cloudName': AppConstants.cloudName2, 
        'uploadPreset': AppConstants.uploadPreset2,  
      },
      {
        'cloudName': AppConstants.cloudName3, 
        'uploadPreset': AppConstants.uploadPreset3,  
      },
    ];

    final random = Random();
    final selectedAccount = cloudinaryAccounts[random.nextInt(cloudinaryAccounts.length)];

    final String cloudName = selectedAccount['cloudName']!;
    final String uploadPreset = selectedAccount['uploadPreset']!;
    
    debugPrint('SIAP DEBUG: Mengunggah modul menggunakan akun Cloudinary: $cloudName');
        
    final Uri uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/raw/upload');
    
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    
    if (response.statusCode == 200) {
      final responseData = await response.stream.bytesToString();
      final jsonMap = json.decode(responseData);
      
      // Mengembalikan URL File DAN Nama Cloud yang dipakai
      return {
        'url': jsonMap['secure_url'],
        'cloudName': cloudName,
      }; 
    } else {
      debugPrint('Cloudinary Error: ${response.statusCode}');
      return null;
    }
  }

  // =======================================================
  // FUNGSI 2: PILIH FILE DAN SIMPAN KE FIRESTORE
  // =======================================================
  Future<void> _pickAndUploadFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'], 
    );

    if (result != null && result.files.single.path != null) {
      File file = File(result.files.single.path!);
      String fileName = result.files.single.name;

      setState(() => _isUploading = true);

      try {
        // PERUBAHAN: Menerima data Map (URL dan Cloud Name)
        Map<String, String>? uploadData = await _uploadToCloudinary(file);

        if (uploadData != null) {
          String downloadUrl = uploadData['url']!;
          String usedCloudName = uploadData['cloudName']!;

          await FirebaseFirestore.instance.collection('modules').add({
            'title': fileName,
            'fileUrl': downloadUrl,       
            'level': widget.level,
            // PERUBAHAN: Menyimpan rekam jejak akun cloud ke database        
            'uploadedVia': usedCloudName, 
            'createdAt': FieldValue.serverTimestamp(),
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Modul berhasil diunggah!'), backgroundColor: Colors.green)
            );
          }
        } else {
          throw Exception("Gagal mendapatkan link dari Cloudinary.");
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red)
          );
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  // =======================================================
  // FUNGSI 3: HAPUS MODUL DARI DATABASE
  // =======================================================
  Future<void> _hapusModul(String docId, String title) async {
    final ok = await siapKonfirmasi(
      context,
      ikon: Icons.delete_outline,
      warna: SiapWarna.merah,
      judul: 'Hapus Modul',
      isi: 'Apakah Anda yakin ingin menghapus modul "$title"?',
      labelOk: 'Ya, Hapus',
    );
    if (!ok) return;

    await FirebaseFirestore.instance.collection('modules').doc(docId).delete();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Modul berhasil dihapus!'), backgroundColor: Colors.green)
      );
    }
  }

  void _bukaModul(Map<String, dynamic> data, String title) {
    final String? fileUrl = data['fileUrl'];
    if (fileUrl != null && fileUrl.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerScreen(
            pdfUrl: fileUrl,
            pdfTitle: title,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link modul tidak ditemukan.'), backgroundColor: Colors.orange)
      );
    }
  }

  Widget _kartuModul(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final title = data['title'] ?? 'Tanpa Nama';
    final tanggal = (data['createdAt'] as Timestamp?)?.toDate();

    return SiapKartu(
      onTap: () => _bukaModul(data, title),
      child: Row(
        children: [
          const SiapIkonKotak(ikon: Icons.picture_as_pdf_outlined, warna: SiapWarna.merah, latar: SiapWarna.merahMuda, ukuran: 50),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: SiapWarna.teks)),
                if (tanggal != null) ...[
                  const SizedBox(height: 2),
                  Text('Diunggah ${DateFormat('d MMM y', 'id_ID').format(tanggal)}',
                      style: const TextStyle(fontSize: 13, color: SiapWarna.teksAbu)),
                ],
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: SiapWarna.indigoMuda,
                    foregroundColor: SiapWarna.indigo,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: const Size(0, 40),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  onPressed: () => _bukaModul(data, title),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Buka Modul'),
                ),
              ],
            ),
          ),
          if (widget.isAdmin) ...[
            const SizedBox(width: 8),
            SiapTombolIkon(
              ikon: Icons.delete_outline,
              tooltip: 'Hapus Modul',
              onPressed: () => _hapusModul(doc.id, title),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('modules')
          .where('level', isEqualTo: widget.level)
          .snapshots(),
      builder: (context, snapshot) {
        final jumlah = snapshot.data?.docs.length;
        Widget isi;
        if (snapshot.hasError) {
          isi = Center(child: Text('Error: ${snapshot.error}'));
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          isi = const Center(child: CircularProgressIndicator());
        } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          isi = SiapKosong(
            ikon: Icons.folder_open_outlined,
            judul: 'Folder kelas ini masih kosong',
            keterangan: widget.isAdmin
                ? 'Unggah modul PDF agar guru bisa membukanya.'
                : 'Belum ada modul yang diunggah admin untuk kelas ini.',
          );
        } else {
          isi = ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            children: snapshot.data!.docs.map(_kartuModul).toList(),
          );
        }

        return Scaffold(
          backgroundColor: SiapWarna.latar,
          appBar: siapAppBar(
            'Modul Kelas ${widget.level}',
            subjudul: jumlah == null || jumlah == 0 ? 'Materi pembelajaran' : '$jumlah modul',
          ),
          body: Column(
            children: [
              Expanded(child: isi),
              if (widget.isAdmin)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isUploading)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.all(Radius.circular(4)),
                              child: LinearProgressIndicator(minHeight: 5, color: SiapWarna.indigo, backgroundColor: SiapWarna.indigoMuda),
                            ),
                          )
                        else
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text('Hanya file PDF', style: TextStyle(fontSize: 13, color: SiapWarna.teksAbu)),
                          ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: siapTombol(SiapWarna.indigo, tinggi: 54),
                            onPressed: _isUploading ? null : _pickAndUploadFile,
                            icon: _isUploading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.upload_file),
                            label: Text(_isUploading ? 'Mengunggah...' : 'Upload Modul (Admin)'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
