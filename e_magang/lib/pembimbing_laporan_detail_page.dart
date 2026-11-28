import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'notification_service.dart';

class PembimbingLaporanDetailPage extends StatefulWidget {
  final int studentId;
  final String studentName;

  const PembimbingLaporanDetailPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<PembimbingLaporanDetailPage> createState() =>
      _PembimbingLaporanDetailPageState();
}

class _PembimbingLaporanDetailPageState
    extends State<PembimbingLaporanDetailPage> {
  bool _isLoading = true;
  bool _isActionSubmitting = false;
  List<dynamic> _laporanList = [];
  final _catatanController = TextEditingController();

  // Astro Net Design Tokens
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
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
    _fetchLaporan();
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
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

  Future<void> _fetchLaporan() async {
    setState(() {
      _isLoading = true;
    });

    final res = await ApiService.getLaporanMahasiswa(widget.studentId);
    if (res['status'] == 'success') {
      setState(() {
        _laporanList = res['data']['laporan'] ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal mengambil data laporan',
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

  Future<void> _processLaporan(int reportId, bool isApprove) async {
    _catatanController.clear();
    final studentDisplayName = _capitalizeName(widget.studentName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _borderColor),
        ),
        title: Text(
          isApprove ? 'Setujui Laporan' : 'Tolak Laporan',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: _textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isApprove
                  ? 'Berikan catatan atau masukan untuk siswa (opsional):'
                  : 'Berikan alasan penolakan laporan harian ini:',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: _textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _catatanController,
              maxLines: 3,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                color: _textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Tulis catatan Anda di sini...',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: const Color(0xFF94A3B8),
                ),
                filled: true,
                fillColor: _bgColor,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _inputBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _inputBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: _primaryColor, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(
                color: _textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final catatanText = _catatanController.text.trim();
              if (!isApprove && catatanText.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Catatan wajib diisi jika laporan ditolak',
                      style: GoogleFonts.plusJakartaSans(fontSize: 13),
                    ),
                    backgroundColor: _dangerText,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }

              Navigator.pop(context);

              setState(() {
                _isActionSubmitting = true;
              });

              Map<String, dynamic> res;
              if (isApprove) {
                res = await ApiService.approveLaporan(
                  reportId,
                  catatan: catatanText.isEmpty ? null : catatanText,
                );
              } else {
                res = await ApiService.rejectLaporan(
                  reportId,
                  catatan: catatanText,
                );
              }

              setState(() {
                _isActionSubmitting = false;
              });

              if (res['status'] == 'success') {
                if (mounted) {
                  NotificationService.showInAppNotification(
                    context,
                    title: isApprove ? 'Laporan Disetujui' : 'Laporan Ditolak',
                    message: isApprove
                        ? 'Laporan siswa $studentDisplayName telah berhasil disetujui.'
                        : 'Laporan siswa $studentDisplayName telah ditolak.',
                    color: isApprove ? _successText : _dangerText,
                    icon: isApprove
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                  );
                }
                _fetchLaporan();
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        res['message'] ?? 'Gagal memperbarui laporan',
                        style: GoogleFonts.plusJakartaSans(fontSize: 13),
                      ),
                      backgroundColor: _dangerText,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isApprove ? _successText : _dangerText,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Simpan',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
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
              'Detail Laporan Harian',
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
      body: _isLoading || _isActionSubmitting
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchLaporan,
              color: _primaryColor,
              child: _laporanList.isEmpty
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
                                Icons.description_outlined,
                                size: 34,
                                color: _textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada laporan harian',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Laporan harian siswa akan tampil di sini.',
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
                      itemCount: _laporanList.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _laporanList[index];
                        final int reportId = item['id'];
                        final dateStr = item['tanggal'] ?? '';
                        final kegiatan = item['kegiatan'] ?? '';
                        final catatan = item['catatan'];
                        final status = item['status'] ?? 'pending';
                        final foto = item['foto'] ?? '';

                        String displayDate = dateStr;
                        try {
                          final parsedDate = DateTime.parse(dateStr);
                          displayDate =
                              DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                                  .format(parsedDate);
                        } catch (_) {}

                        final String serverBase = ApiService.getServerBase();
                        final String imageUrl =
                            foto.isNotEmpty ? '$serverBase/$foto' : '';

                        return Container(
                          decoration: BoxDecoration(
                            color: _surfaceColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 13),
                                child: Row(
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
                              ),
                              const Divider(
                                  height: 1, color: Color(0xFFF1F5F9)),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kegiatan',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      kegiatan,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13.5,
                                        color: _textPrimary,
                                        height: 1.5,
                                      ),
                                    ),
                                    if (imageUrl.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.network(
                                          imageUrl,
                                          height: 160,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              height: 110,
                                              decoration: BoxDecoration(
                                                color: _bgColor,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                    color: _borderColor),
                                              ),
                                              alignment: Alignment.center,
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  const Icon(
                                                    Icons.broken_image_outlined,
                                                    color: _textSecondary,
                                                    size: 28,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Gagal memuat gambar',
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontSize: 11.5,
                                                      color: _textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                    if (catatan != null &&
                                        catatan.toString().trim().isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _bgColor,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border:
                                              Border.all(color: _borderColor),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons
                                                      .chat_bubble_outline_rounded,
                                                  size: 13,
                                                  color: _textSecondary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  status == 'pending'
                                                      ? 'Catatan Siswa'
                                                      : 'Catatan Pembimbing',
                                                  style: GoogleFonts
                                                      .plusJakartaSans(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: _textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              catatan.toString(),
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 12.5,
                                                color: const Color(0xFF334155),
                                                height: 1.45,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    if (status.toLowerCase() == 'pending') ...[
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: SizedBox(
                                              height: 42,
                                              child: ElevatedButton.icon(
                                                onPressed: () =>
                                                    _processLaporan(
                                                        reportId, true),
                                                icon: const Icon(
                                                    Icons.check_rounded,
                                                    color: Colors.white,
                                                    size: 17),
                                                label: Text(
                                                  'Setujui',
                                                  style: GoogleFonts
                                                      .plusJakartaSans(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: _successText,
                                                  elevation: 0,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: SizedBox(
                                              height: 42,
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _processLaporan(
                                                        reportId, false),
                                                icon: const Icon(
                                                    Icons.close_rounded,
                                                    color: _dangerText,
                                                    size: 17),
                                                label: Text(
                                                  'Tolak',
                                                  style: GoogleFonts
                                                      .plusJakartaSans(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: _dangerText,
                                                  ),
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  side: const BorderSide(
                                                      color: _dangerText),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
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
    final normalized = status.toLowerCase();
    Color bgColor;
    Color textColor;
    String label;

    if (normalized == 'approved' ||
        normalized == 'setuju' ||
        normalized == 'disetujui') {
      bgColor = _successBg;
      textColor = _successText;
      label = 'Disetujui';
    } else if (normalized == 'rejected' ||
        normalized == 'tolak' ||
        normalized == 'ditolak') {
      bgColor = _dangerBg;
      textColor = _dangerText;
      label = 'Ditolak';
    } else {
      bgColor = _warningBg;
      textColor = _warningText;
      label = 'Menunggu';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
