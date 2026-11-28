import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';

class PembimbingAbsensiDetailPage extends StatefulWidget {
  final int studentId;
  final String studentName;

  const PembimbingAbsensiDetailPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<PembimbingAbsensiDetailPage> createState() =>
      _PembimbingAbsensiDetailPageState();
}

class _PembimbingAbsensiDetailPageState
    extends State<PembimbingAbsensiDetailPage> {
  bool _isLoading = true;
  List<dynamic> _riwayatAbsensi = [];

  // Astro Net Design Tokens
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _softTint = Color(0xFFF0F9FF);
  static const Color _borderColor = Color(0xFFE2E8F0);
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
    _fetchAbsensi();
  }

  String _capitalizeName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Siswa';
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? ''
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  Future<void> _fetchAbsensi() async {
    setState(() {
      _isLoading = true;
    });

    final res = await ApiService.getAbsensiDetailMahasiswa(widget.studentId);
    if (res['status'] == 'success') {
      setState(() {
        _riwayatAbsensi = res['data']['riwayat'] ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal mengambil data absensi',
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

  void _showImageDialog(String imageUrl, String title) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: _surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBar(
              elevation: 0,
              backgroundColor: _surfaceColor,
              surfaceTintColor: Colors.transparent,
              title: Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary,
                ),
              ),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded, color: _textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, thickness: 1, color: _borderColor),
              ),
            ),
            InteractiveViewer(
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 200,
                  color: _bgColor,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    size: 40,
                    color: _textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final studentDisplayName = _capitalizeName(widget.studentName);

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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Absensi',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                color: _textPrimary,
                fontSize: 16,
              ),
            ),
            Text(
              studentDisplayName,
              style: GoogleFonts.plusJakartaSans(
                color: _primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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
              onRefresh: _fetchAbsensi,
              color: _primaryColor,
              child: _riwayatAbsensi.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.7,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.history_toggle_off_rounded,
                                size: 34,
                                color: _textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada riwayat absensi',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Riwayat kehadiran siswa akan tampil di sini.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: _textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _riwayatAbsensi.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _riwayatAbsensi[index];
                        final dateStr = item['tgl_absen'] ?? '';
                        final checkIn = (item['jam_masuk'] ?? '-').toString();
                        final checkOut = (item['jam_keluar'] ?? '-').toString();
                        final status = (item['status'] ?? 'Hadir').toString();
                        final validasi =
                            (item['status_validasi'] ?? 'pending').toString();
                        final fotoMasuk = (item['foto_bukti'] ?? '').toString();
                        final fotoKeluar =
                            (item['foto_keluar'] ?? '').toString();
                        final keterangan =
                            (item['keterangan'] ?? '-').toString();

                        String displayDate = dateStr;
                        try {
                          final parsedDate = DateTime.parse(dateStr);
                          displayDate =
                              DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                                  .format(parsedDate);
                        } catch (_) {}

                        final String serverBase = ApiService.getServerBase();
                        final String urlMasuk = fotoMasuk.isNotEmpty
                            ? '$serverBase/$fotoMasuk'
                            : '';
                        final String urlKeluar = fotoKeluar.isNotEmpty
                            ? '$serverBase/$fotoKeluar'
                            : '';

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _surfaceColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Date & Status Row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayDate,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                        color: _textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _buildStatusBadge(status),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(
                                  height: 1, color: Color(0xFFF1F5F9)),
                              const SizedBox(height: 12),

                              // Time Details
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTimeDetailBox(
                                      'Jam Masuk',
                                      checkIn,
                                      Icons.login_rounded,
                                      _successText,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildTimeDetailBox(
                                      'Jam Keluar',
                                      checkOut,
                                      Icons.logout_rounded,
                                      _dangerText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Keterangan
                              Text(
                                'Keterangan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                keterangan,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: _textPrimary,
                                  height: 1.4,
                                ),
                              ),

                              if (urlMasuk.isNotEmpty ||
                                  urlKeluar.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    if (urlMasuk.isNotEmpty)
                                      Expanded(
                                        child: _buildPhotoThumbnail(
                                            'Foto Masuk', urlMasuk),
                                      ),
                                    if (urlMasuk.isNotEmpty &&
                                        urlKeluar.isNotEmpty)
                                      const SizedBox(width: 10),
                                    if (urlKeluar.isNotEmpty)
                                      Expanded(
                                        child: _buildPhotoThumbnail(
                                            'Foto Keluar', urlKeluar),
                                      ),
                                  ],
                                ),
                              ],

                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Status Validasi: ',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: _textSecondary,
                                    ),
                                  ),
                                  Text(
                                    validasi == 'approved'
                                        ? 'Valid'
                                        : (validasi == 'rejected'
                                            ? 'Ditolak'
                                            : 'Menunggu'),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

  Widget _buildTimeDetailBox(
      String title, String time, IconData icon, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  color: _textSecondary,
                ),
              ),
              Text(
                time,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoThumbnail(String label, String url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _textSecondary,
          ),
        ),
        const SizedBox(height: 5),
        InkWell(
          onTap: () => _showImageDialog(url, label),
          borderRadius: BorderRadius.circular(10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              url,
              height: 86,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 86,
                decoration: BoxDecoration(
                  color: _bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderColor),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.broken_image_outlined,
                  color: _textSecondary,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
