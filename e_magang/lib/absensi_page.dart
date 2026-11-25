import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'notification_service.dart';
import 'scan_qr_absensi_page.dart';

class AbsensiPage extends StatefulWidget {
  const AbsensiPage({super.key});

  @override
  State<AbsensiPage> createState() => _AbsensiPageState();
}

class _AbsensiPageState extends State<AbsensiPage> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  String _statusMagang = 'pending';
  bool _sudahAbsen = false;
  Map<String, dynamic>? _absenHariIni;
  List<dynamic> _riwayat = [];

  final _keteranganController = TextEditingController();
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchAbsensiData();
  }

  @override
  void dispose() {
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _fetchAbsensiData() async {
    setState(() {
      _isLoading = true;
      _selectedImage = null;
      _selectedImageBytes = null;
      _keteranganController.clear();
    });

    final res = await ApiService.getAbsensi();
    if (res['status'] == 'success') {
      setState(() {
        _statusMagang = res['data']['status_magang'] ?? 'pending';
        _sudahAbsen = res['data']['sudah_absen'] ?? false;
        _absenHariIni = res['data']['absen_hari_ini'];
        _riwayat = res['data']['riwayat'] ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal memuat data absensi')),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 50,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        setState(() {
          _selectedImage = photo;
          _selectedImageBytes = bytes;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil gambar: $e')),
      );
    }
  }

  Future<void> _submitAbsenMasuk() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto bukti wajib diambil')),
      );
      return;
    }
    if (_keteranganController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keterangan kehadiran wajib diisi')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final res = await ApiService.absenMasuk(
      keterangan: _keteranganController.text.trim(),
      filePath: _selectedImage?.path,
      fileBytes: _selectedImageBytes,
    );

    setState(() {
      _isSubmitting = false;
    });

    if (res['status'] == 'success') {
      if (mounted) {
        NotificationService.showInAppNotification(
          context,
          title: 'Absensi Masuk Sukses! 💼',
          message: 'Anda telah berhasil melakukan absen masuk hari ini.',
          color: const Color(0xFF10B981),
          icon: Icons.check_circle_rounded,
        );
      }
      _fetchAbsensiData();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal absen masuk')),
        );
      }
    }
  }

  Future<void> _submitAbsenPulang() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto bukti pulang wajib diambil')),
      );
      return;
    }
    if (_absenHariIni == null || _absenHariIni!['id'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID absensi tidak valid')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final res = await ApiService.absenPulang(
      absensiId: _absenHariIni!['id'],
      filePath: _selectedImage?.path,
      fileBytes: _selectedImageBytes,
    );

    setState(() {
      _isSubmitting = false;
    });

    if (res['status'] == 'success') {
      if (mounted) {
        NotificationService.showInAppNotification(
          context,
          title: 'Absensi Pulang Sukses! 🏠',
          message: 'Hati-hati di jalan, terima kasih atas pekerjaan hari ini.',
          color: const Color(0xFF10B981),
          icon: Icons.check_circle_rounded,
        );
      }
      _fetchAbsensiData();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal absen pulang')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF3CB9E0); // Cyan Blue
    const gradientStart = Color(0xFF4AC1E0);
    const gradientEnd = Color(0xFF3CB9E0);
    const accentColor = Color(0xFF0F172A); // Slate 900
    const lightGrey = Color(0xFFF0F9FF); // Soft light blue/cyan background

    final String formatTglHariIni = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());

    return Scaffold(
      backgroundColor: lightGrey,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Absensi Harian',
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.bold,
            color: accentColor,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pindai QR Monitor',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF10B981), size: 22),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ScanQrAbsensiPage(
                    defaultTipe: !_sudahAbsen ? 'masuk' : (_absenHariIni?['jam_keluar'] == null ? 'pulang' : 'auto'),
                  ),
                ),
              ).then((updated) {
                if (updated == true) {
                  _fetchAbsensiData();
                }
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(primaryColor)))
          : RefreshIndicator(
              onRefresh: _fetchAbsensiData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Date card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: primaryColor.withOpacity(0.2)),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.today_rounded, color: primaryColor, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hari Ini',
                                  style: GoogleFonts.roboto(
                                    fontSize: 11,
                                    color: const Color(0xFF64748B),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatTglHariIni,
                                  style: GoogleFonts.roboto(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Absensi Control Card
                    if (_statusMagang.toLowerCase() != 'diterima') ...[
                      // Belum Diterima warning
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.lock_clock_rounded, color: Color(0xFFD97706), size: 48),
                            const SizedBox(height: 12),
                            Text(
                              'Akses Absensi Dikunci',
                              style: GoogleFonts.roboto(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Status pendaftaran magang Anda belum DITERIMA oleh Admin. Absensi hanya dapat diakses setelah status Anda diterima.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.roboto(
                                fontSize: 13,
                                color: const Color(0xFFB45309),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    ] else ...[
                      // TOMBOL SCAN QR MONITOR KANTOR (Fitur Utama Ala EdLink)
                      if (!_sudahAbsen || (_absenHariIni != null && _absenHariIni!['jam_keluar'] == null))
                        Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF047857), Color(0xFF10B981)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF10B981).withOpacity(0.35),
                                blurRadius: 15,
                                offset: const Offset(0, 6),
                              )
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ScanQrAbsensiPage(
                                      defaultTipe: !_sudahAbsen
                                          ? 'masuk'
                                          : (_absenHariIni?['jam_keluar'] == null ? 'pulang' : 'auto'),
                                    ),
                                  ),
                                ).then((updated) {
                                  if (updated == true) {
                                    _fetchAbsensiData();
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                                      ),
                                      child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 28),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                'Pindai QR Monitor',
                                                style: GoogleFonts.plusJakartaSans(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withOpacity(0.25),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  'Instan ✨',
                                                  style: GoogleFonts.plusJakartaSans(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              )
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'Arahkan kamera ke layar portal kantor untuk presensi otomatis',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              color: Colors.white.withOpacity(0.9),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      if (!_sudahAbsen)
                        // TAMPILAN ABSEN MASUK
                        _buildAbsenFormCard(
                          title: 'Absen Masuk',
                          subtitle: 'Unggah foto selfie & tulis keterangan untuk memulai hari',
                          buttonLabel: 'Kirim Absen Masuk',
                          onPressed: _isSubmitting ? null : _submitAbsenMasuk,
                          primaryColor: primaryColor,
                          gradientStart: gradientStart,
                          gradientEnd: gradientEnd,
                          showKeterangan: true,
                        )
                      else if (_absenHariIni != null && _absenHariIni!['jam_keluar'] == null)
                        // TAMPILAN ABSEN PULANG
                        _buildAbsenFormCard(
                          title: 'Absen Pulang',
                          subtitle: 'Sudah selesai magang hari ini? Silakan unggah foto selfie pulang',
                          buttonLabel: 'Kirim Absen Pulang',
                          onPressed: _isSubmitting ? null : _submitAbsenPulang,
                          primaryColor: const Color(0xFFEF4444),
                          gradientStart: const Color(0xFFF87171),
                          gradientEnd: const Color(0xFFEF4444),
                          showKeterangan: false,
                          checkedInTime: _absenHariIni!['jam_masuk'],
                        )
                      else
                        // SUDAH ABSEN MASUK & PULANG
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF10B981).withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 48),
                              const SizedBox(height: 12),
                              Text(
                                'Absensi Hari Ini Lengkap',
                                style: GoogleFonts.roboto(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF065F46),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Anda sudah mengisi absen masuk dan absen pulang untuk hari ini. Terima kasih atas kerja kerasnya!',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.roboto(
                                  fontSize: 13,
                                  color: const Color(0xFF047857),
                                  height: 1.5,
                                ),
                              ),
                              if (_absenHariIni != null) ...[
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    _buildAbsenTimeLabel('Masuk', _absenHariIni!['jam_masuk']),
                                    _buildAbsenTimeLabel('Pulang', _absenHariIni!['jam_keluar']),
                                  ],
                                )
                              ]
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 28),

                    // Riwayat Section
                    Text(
                      'Riwayat Kehadiran',
                      style: GoogleFonts.roboto(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_riwayat.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        alignment: Alignment.center,
                        child: Column(
                          children: [
                            Icon(Icons.folder_open_outlined, size: 48, color: primaryColor.withOpacity(0.4)),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada riwayat absensi',
                              style: GoogleFonts.roboto(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _riwayat.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = _riwayat[index];
                          final dateStr = item['tgl_absen'] ?? '';
                          final checkIn = item['jam_masuk'] ?? '-';
                          final checkOut = item['jam_keluar'] ?? '-';
                          final status = item['status'] ?? 'Hadir';
                          final validasi = item['status_validasi'] ?? 'pending';

                          // Format Date
                          String displayDate = dateStr;
                          try {
                            final parsedDate = DateTime.parse(dateStr);
                            displayDate = DateFormat('dd MMM yyyy').format(parsedDate);
                          } catch (_) {}

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: primaryColor.withOpacity(0.15)),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryColor.withOpacity(0.02),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayDate,
                                      style: GoogleFonts.roboto(
                                        fontWeight: FontWeight.bold,
                                        color: accentColor,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(Icons.login, size: 14, color: Colors.green[600]),
                                        const SizedBox(width: 4),
                                        Text(
                                          checkIn,
                                          style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[700]),
                                        ),
                                        const SizedBox(width: 12),
                                        Icon(Icons.logout, size: 14, color: Colors.red[600]),
                                        const SizedBox(width: 4),
                                        Text(
                                          checkOut,
                                          style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[700]),
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: primaryColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        status,
                                        style: GoogleFonts.roboto(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      validasi == 'approved' ? 'Valid' : (validasi == 'rejected' ? 'Ditolak' : 'Pending'),
                                      style: GoogleFonts.roboto(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: validasi == 'approved'
                                            ? Colors.green[700]
                                            : (validasi == 'rejected' ? Colors.red[700] : Colors.amber[800]),
                                      ),
                                    )
                                  ],
                                )
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAbsenTimeLabel(String title, String? time) {
    return Column(
      children: [
        Text(
          'Absen $title',
          style: GoogleFonts.roboto(
            fontSize: 11,
            color: const Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          time ?? '-',
          style: GoogleFonts.roboto(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildAbsenFormCard({
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback? onPressed,
    required Color primaryColor,
    required Color gradientStart,
    required Color gradientEnd,
    required bool showKeterangan,
    String? checkedInTime,
  }) {
    final textSlate = const Color(0xFF334155);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
        border: Border.all(color: primaryColor.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              if (checkedInTime != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Masuk: $checkedInTime',
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF059669),
                    ),
                  ),
                )
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: const Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          // Foto Capture Box (Gaya Modern)
          InkWell(
            onTap: _isSubmitting ? null : _pickImage,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primaryColor.withOpacity(0.4)),
              ),
              child: _selectedImageBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_enhance_rounded, size: 40, color: primaryColor),
                        const SizedBox(height: 8),
                        Text(
                          'Ambil Foto Selfie',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textSlate,
                          ),
                        ),
                        Text(
                          'Kamera HP',
                          style: GoogleFonts.roboto(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // Keterangan Input (jika Absen Masuk)
          if (showKeterangan) ...[
            TextFormField(
              controller: _keteranganController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: 'Keterangan Kehadiran',
                hintText: 'Contoh: Hadir di Kantor, WFH, dll.',
                labelStyle: GoogleFonts.roboto(color: const Color(0xFF64748B)),
                prefixIcon: Icon(Icons.info_outline, color: primaryColor),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: primaryColor.withOpacity(0.2)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: primaryColor, width: 2),
                ),
              ),
              style: GoogleFonts.roboto(fontSize: 14),
            ),
            const SizedBox(height: 20),
          ],

          // Submit Button dengan Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [gradientStart, gradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                )
              ],
            ),
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      buttonLabel,
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
