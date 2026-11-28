import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';

class SertifikatPage extends StatefulWidget {
  const SertifikatPage({super.key});

  @override
  State<SertifikatPage> createState() => _SertifikatPageState();
}

class _SertifikatPageState extends State<SertifikatPage> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  Map<String, dynamic>? _sertifikat;
  String _statusMagang = 'pending';

  // Astro Net Design Tokens
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _primaryDark = Color(0xFF0369A1);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _successColor = Color(0xFF059669);
  static const Color _warningColor = Color(0xFFD97706);
  static const Color _dangerColor = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    _fetchSertifikatData();
  }

  Future<void> _fetchSertifikatData() async {
    setState(() {
      _isLoading = true;
    });

    final statusRes = await ApiService.getUserStatus();
    if (statusRes['status'] == 'success' &&
        statusRes['data']['pendaftaran'] != null) {
      _statusMagang =
          statusRes['data']['pendaftaran']['status_pendaftaran'] ?? 'pending';
    } else {
      _statusMagang = 'belum mendaftar';
    }

    final res = await ApiService.getSertifikat();
    if (res['status'] == 'success') {
      setState(() {
        _sertifikat = res['data'];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal mengambil data sertifikat',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleAjukan() async {
    setState(() {
      _isSubmitting = true;
    });

    final res = await ApiService.ajukanSertifikat();

    setState(() {
      _isSubmitting = false;
    });

    if (res['status'] == 'success') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Pengajuan sertifikat berhasil dikirim!',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      _fetchSertifikatData();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal mengajukan sertifikat',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleCetak() async {
    if (_sertifikat == null || _sertifikat!['id'] == null) return;

    final int sertifikatId = _sertifikat!['id'];
    final urlStr = '${ApiService.getServerBase()}/cetak-sertifikat/$sertifikatId';
    final url = Uri.parse(urlStr);

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw 'Tidak dapat membuka rute sertifikat.';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal membuka sertifikat: $e',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String statusPengajuan = _sertifikat != null
        ? (_sertifikat!['status_pengajuan'] ?? 'pending')
            .toString()
            .toLowerCase()
        : 'belum_diajukan';

    final bool isDiterima = _statusMagang.toLowerCase() == 'diterima';
    final bool isApproved = statusPengajuan == 'approved' ||
        statusPengajuan == 'setuju' ||
        statusPengajuan == 'disetujui';
    final bool isRejected = statusPengajuan == 'rejected' ||
        statusPengajuan == 'tolak' ||
        statusPengajuan == 'ditolak';
    final bool isPending =
        statusPengajuan == 'pending' || statusPengajuan == 'menunggu_verifikasi';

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
          'Sertifikat Magang',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            color: _textPrimary,
            fontSize: 17,
          ),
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
              onRefresh: _fetchSertifikatData,
              color: _primaryColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Credential-Style Gradient Header Card
                    _buildCredentialHeaderCard(
                      isApproved: isApproved,
                      isPending: isPending,
                      isRejected: isRejected,
                      isDiterima: isDiterima,
                    ),
                    const SizedBox(height: 16),

                    // 2. 3-Step Horizontal Status Stepper
                    _buildStatusStepperCard(
                      isDiterima: isDiterima,
                      statusPengajuan: statusPengajuan,
                      isApproved: isApproved,
                      isPending: isPending,
                      isRejected: isRejected,
                    ),
                    const SizedBox(height: 16),

                    // 3. Status Detail Card & Action CTA
                    if (!isDiterima) ...[
                      _buildStatusCard(
                        icon: Icons.lock_outline_rounded,
                        color: _dangerColor,
                        title: 'Akses Pengajuan Terkunci',
                        message:
                            'Status pendaftaran magang Anda belum DITERIMA. Anda baru dapat mengajukan sertifikat kelulusan setelah resmi diterima dan menyelesaikan seluruh masa magang.',
                      ),
                    ] else if (statusPengajuan == 'belum_diajukan') ...[
                      _buildStatusCard(
                        icon: Icons.card_membership_rounded,
                        color: _primaryColor,
                        title: 'Belum Ada Pengajuan',
                        message:
                            'Anda belum mengajukan sertifikat kelulusan magang. Jika seluruh kewajiban magang telah selesai, silakan tekan tombol di bawah untuk mengajukan.',
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _handleAjukan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                _primaryColor.withOpacity(0.55),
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
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : Text(
                                  'Ajukan Sertifikat',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ] else if (isPending) ...[
                      _buildStatusCard(
                        icon: Icons.hourglass_top_rounded,
                        color: _warningColor,
                        title: 'Menunggu Verifikasi Admin',
                        message:
                            'Pengajuan sertifikat Anda telah dikirim ke Admin dan sedang ditinjau. Silakan periksa halaman ini secara berkala.',
                      ),
                    ] else if (isApproved) ...[
                      _buildStatusCard(
                        icon: Icons.verified_rounded,
                        color: _successColor,
                        title: 'Sertifikat Telah Terbit',
                        message:
                            'Selamat! Sertifikat kelulusan magang Anda telah diterbitkan oleh Admin. Tekan tombol di bawah untuk melihat dan mencetak sertifikat.',
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _handleCetak,
                          icon: const Icon(Icons.print_rounded,
                              color: Colors.white, size: 20),
                          label: Text(
                            'Cetak / Unduh PDF',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ] else if (isRejected) ...[
                      _buildStatusCard(
                        icon: Icons.cancel_outlined,
                        color: _dangerColor,
                        title: 'Pengajuan Ditolak',
                        message:
                            'Pengajuan sertifikat Anda ditolak oleh Admin. Silakan hubungi Pembimbing Lapangan Anda untuk informasi lebih lanjut.',
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCredentialHeaderCard({
    required bool isApproved,
    required bool isPending,
    required bool isRejected,
    required bool isDiterima,
  }) {
    String statusPill;
    if (!isDiterima) {
      statusPill = 'Terkunci';
    } else if (isApproved) {
      statusPill = 'Terbit';
    } else if (isPending) {
      statusPill = 'Verifikasi Admin';
    } else if (isRejected) {
      statusPill = 'Ditolak';
    } else {
      statusPill = 'Siap Diajukan';
    }

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primaryColor, _primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          // Subtle Astro Net pixel squares accent
          Positioned(
            top: 14,
            right: 18,
            child: Transform.rotate(
              angle: 0.2,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          Positioned(
            top: 44,
            right: 48,
            child: Transform.rotate(
              angle: -0.15,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 18,
            right: 26,
            child: Transform.rotate(
              angle: 0.25,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusPill,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Sertifikat Kelulusan Magang',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'PT Media Balai Nusa • Astro Net',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Diberikan kepada siswa yang telah berhasil menyelesaikan periode magang secara penuh.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.82),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusStepperCard({
    required bool isDiterima,
    required String statusPengajuan,
    required bool isApproved,
    required bool isPending,
    required bool isRejected,
  }) {
    // Step states: 0 = inactive, 1 = active, 2 = done, 3 = error
    int step1 = 0;
    int step2 = 0;
    int step3 = 0;

    if (isDiterima) {
      if (statusPengajuan == 'belum_diajukan') {
        step1 = 1;
      } else if (isPending) {
        step1 = 2;
        step2 = 1;
      } else if (isApproved) {
        step1 = 2;
        step2 = 2;
        step3 = 2;
      } else if (isRejected) {
        step1 = 2;
        step2 = 3;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alur Penerbitan Sertifikat',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStepNode(
                number: '1',
                label: 'Pengajuan',
                state: step1,
                activeColor: _primaryColor,
              ),
              _buildStepConnector(isActive: step1 == 2),
              _buildStepNode(
                number: '2',
                label: 'Verifikasi\nAdmin',
                state: step2,
                activeColor: _warningColor,
              ),
              _buildStepConnector(isActive: step2 == 2),
              _buildStepNode(
                number: '3',
                label: 'Terbit',
                state: step3,
                activeColor: _successColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepNode({
    required String number,
    required String label,
    required int state,
    required Color activeColor,
  }) {
    Color circleBg;
    Color borderCol;
    Widget child;
    Color textCol;

    if (state == 2) {
      circleBg = _successColor;
      borderCol = _successColor;
      child = const Icon(Icons.check_rounded, size: 16, color: Colors.white);
      textCol = _textPrimary;
    } else if (state == 3) {
      circleBg = _dangerColor;
      borderCol = _dangerColor;
      child = const Icon(Icons.close_rounded, size: 16, color: Colors.white);
      textCol = _dangerColor;
    } else if (state == 1) {
      circleBg = activeColor;
      borderCol = activeColor;
      child = Text(
        number,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
      textCol = _textPrimary;
    } else {
      circleBg = _bgColor;
      borderCol = const Color(0xFFCBD5E1);
      child = Text(
        number,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _textSecondary,
        ),
      );
      textCol = _textSecondary;
    }

    return SizedBox(
      width: 72,
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: circleBg,
              shape: BoxShape.circle,
              border: Border.all(color: borderCol, width: 1.5),
            ),
            alignment: Alignment.center,
            child: child,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: state > 0 ? FontWeight.w600 : FontWeight.w500,
              color: textCol,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepConnector({required bool isActive}) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(top: 13),
        color: isActive ? _successColor : _borderColor,
      ),
    );
  }

  Widget _buildStatusCard({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return Container(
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
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: _textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
