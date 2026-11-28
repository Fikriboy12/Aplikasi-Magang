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

  // Astro Net Design Tokens
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _primaryDark = Color(0xFF0369A1);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _softTint = Color(0xFFF0F9FF);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _inputBorder = Color(0xFFCBD5E1);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _successText = Color(0xFF059669);
  static const Color _successBg = Color(0xFFECFDF5);
  static const Color _warningText = Color(0xFFD97706);
  static const Color _warningBg = Color(0xFFFFFBEB);
  static const Color _dangerText = Color(0xFFDC2626);
  static const Color _dangerBg = Color(0xFFFEF2F2);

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
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal memuat data absensi',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerText,
            behavior: SnackBarBehavior.floating,
          ),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal mengambil gambar: $e',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerText,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _submitAbsenMasuk() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Foto bukti wajib diambil',
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
          backgroundColor: _dangerText,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_keteranganController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Keterangan kehadiran wajib diisi',
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
          backgroundColor: _dangerText,
          behavior: SnackBarBehavior.floating,
        ),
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
          title: 'Absensi Masuk Berhasil',
          message: 'Anda telah berhasil melakukan absen masuk hari ini.',
          color: _successText,
          icon: Icons.check_circle_rounded,
        );
      }
      _fetchAbsensiData();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal absen masuk',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerText,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _submitAbsenPulang() async {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Foto bukti pulang wajib diambil',
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
          backgroundColor: _dangerText,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_absenHariIni == null || _absenHariIni!['id'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ID absensi tidak valid',
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
          backgroundColor: _dangerText,
          behavior: SnackBarBehavior.floating,
        ),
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
          title: 'Absensi Pulang Berhasil',
          message: 'Terima kasih atas aktivitas magang Anda hari ini.',
          color: _successText,
          icon: Icons.check_circle_rounded,
        );
      }
      _fetchAbsensiData();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal absen pulang',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerText,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openQrScanner() {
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
  }

  @override
  Widget build(BuildContext context) {
    final String formatTglHariIni =
        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _surfaceColor,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Absensi Harian',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            color: _textPrimary,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pindai QR Presensi',
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: const BoxDecoration(
                color: _softTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: _primaryColor,
                size: 20,
              ),
            ),
            onPressed: _openQrScanner,
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchAbsensiData,
              color: _primaryColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Date Card
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: _surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _borderColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _softTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.calendar_today_outlined,
                              color: _primaryColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hari Ini',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: _textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatTglHariIni,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Absensi Control Card
                    if (_statusMagang.toLowerCase() != 'diterima') ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _warningBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.lock_clock_rounded,
                              color: _warningText,
                              size: 42,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Akses Absensi Dikunci',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Status pendaftaran magang Anda belum DITERIMA oleh Admin. Absensi hanya dapat diakses setelah status Anda diterima.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                color: const Color(0xFFB45309),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // Banner Pindai QR Presensi
                      if (!_sudahAbsen ||
                          (_absenHariIni != null &&
                              _absenHariIni!['jam_keluar'] == null))
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_primaryColor, _primaryDark],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _openQrScanner,
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.18),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.qr_code_scanner_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Pindai QR Presensi',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Arahkan kamera ke QR Pembimbing untuk presensi otomatis',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11.5,
                                              color:
                                                  Colors.white.withOpacity(0.88),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      if (!_sudahAbsen)
                        _buildAbsenFormCard(
                          title: 'Absen Masuk',
                          subtitle:
                              'Ambil foto selfie langsung & tulis keterangan kehadiran hari ini',
                          buttonLabel: 'Kirim Absen Masuk',
                          buttonColor: _primaryColor,
                          onPressed: _isSubmitting ? null : _submitAbsenMasuk,
                          showKeterangan: true,
                        )
                      else if (_absenHariIni != null &&
                          _absenHariIni!['jam_keluar'] == null)
                        _buildAbsenFormCard(
                          title: 'Absen Pulang',
                          subtitle:
                              'Sudah selesai magang hari ini? Ambil foto selfie pulang',
                          buttonLabel: 'Kirim Absen Pulang',
                          buttonColor: _dangerText,
                          onPressed: _isSubmitting ? null : _submitAbsenPulang,
                          showKeterangan: false,
                          checkedInTime: _absenHariIni!['jam_masuk'],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _surfaceColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: const BoxDecoration(
                                  color: _successBg,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_circle_rounded,
                                  color: _successText,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Absensi Hari Ini Lengkap',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Anda sudah melakukan absen masuk dan pulang untuk hari ini.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  color: _textSecondary,
                                  height: 1.45,
                                ),
                              ),
                              if (_absenHariIni != null) ...[
                                const SizedBox(height: 16),
                                const Divider(
                                    height: 1, color: Color(0xFFF1F5F9)),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildAbsenTimeLabel(
                                          'Masuk', _absenHariIni!['jam_masuk']),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 32,
                                      color: _borderColor,
                                    ),
                                    Expanded(
                                      child: _buildAbsenTimeLabel('Pulang',
                                          _absenHariIni!['jam_keluar']),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 24),

                    // Riwayat Section
                    Text(
                      'Riwayat Kehadiran',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_riwayat.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 36, horizontal: 20),
                        decoration: BoxDecoration(
                          color: _surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _borderColor),
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.history_toggle_off_rounded,
                                size: 28,
                                color: _textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada riwayat absensi',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _riwayat.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = _riwayat[index];
                          final dateStr = item['tgl_absen'] ?? '';
                          final checkIn = item['jam_masuk'] ?? '-';
                          final checkOut = item['jam_keluar'] ?? '-';
                          final status = item['status'] ?? 'Hadir';
                          final validasi = item['status_validasi'] ?? 'pending';

                          String displayDate = dateStr;
                          try {
                            final parsedDate = DateTime.parse(dateStr);
                            displayDate = DateFormat('EEEE, dd MMM yyyy', 'id_ID')
                                .format(parsedDate);
                          } catch (_) {}

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _surfaceColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _borderColor),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        displayDate,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600,
                                          color: _textPrimary,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.login_rounded,
                                              size: 14, color: _successText),
                                          const SizedBox(width: 4),
                                          Text(
                                            checkIn.toString(),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12,
                                              color: _textSecondary,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          const Icon(Icons.logout_rounded,
                                              size: 14, color: _dangerText),
                                          const SizedBox(width: 4),
                                          Text(
                                            checkOut.toString(),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12,
                                              color: _textSecondary,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _buildStatusBadge(status.toString()),
                                    const SizedBox(height: 5),
                                    Text(
                                      validasi == 'approved'
                                          ? 'Valid'
                                          : (validasi == 'rejected'
                                              ? 'Ditolak'
                                              : 'Menunggu'),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: validasi == 'approved'
                                            ? _successText
                                            : (validasi == 'rejected'
                                                ? _dangerText
                                                : _warningText),
                                      ),
                                    ),
                                  ],
                                ),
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

  Widget _buildStatusBadge(String status) {
    final s = status.toLowerCase();
    Color bg = _softTint;
    Color text = _primaryColor;
    if (s == 'hadir') {
      bg = _successBg;
      text = _successText;
    } else if (s == 'terlambat' || s == 'izin' || s == 'sakit') {
      bg = _warningBg;
      text = _warningText;
    } else if (s == 'alfa') {
      bg = _dangerBg;
      text = _dangerText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  Widget _buildAbsenTimeLabel(String title, dynamic time) {
    return Column(
      children: [
        Text(
          'Absen $title',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            color: _textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          (time ?? '-').toString(),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildAbsenFormCard({
    required String title,
    required String subtitle,
    required String buttonLabel,
    required Color buttonColor,
    required VoidCallback? onPressed,
    required bool showKeterangan,
    dynamic checkedInTime,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              if (checkedInTime != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _successBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Masuk: $checkedInTime',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _successText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: _textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Foto Capture Box
          InkWell(
            onTap: _isSubmitting ? null : _pickImage,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 176,
              decoration: BoxDecoration(
                color: _softTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF7DD3FC)),
              ),
              child: _selectedImageBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Image.memory(_selectedImageBytes!,
                          fit: BoxFit.cover),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE0F2FE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            size: 24,
                            color: _primaryColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Ambil Foto Selfie',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ketuk untuk membuka kamera',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),

          if (showKeterangan) ...[
            TextFormField(
              controller: _keteranganController,
              enabled: !_isSubmitting,
              maxLines: 2,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                color: _textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Tulis keterangan kehadiran (misal: Hadir di kantor)',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: const Color(0xFF94A3B8),
                ),
                filled: true,
                fillColor: _bgColor,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _inputBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _inputBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: _primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: buttonColor.withOpacity(0.55),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      buttonLabel,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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
