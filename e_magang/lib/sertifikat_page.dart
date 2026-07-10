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
    if (statusRes['status'] == 'success' && statusRes['data']['pendaftaran'] != null) {
      _statusMagang = statusRes['data']['pendaftaran']['status_pendaftaran'] ?? 'pending';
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
          SnackBar(content: Text(res['message'] ?? 'Gagal mengambil data sertifikat')),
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
          SnackBar(content: Text(res['message'] ?? 'Pengajuan sertifikat berhasil dikirim!')),
        );
      }
      _fetchSertifikatData();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal mengajukan sertifikat')),
        );
      }
    }
  }

  Future<void> _handleCetak() async {
    if (_sertifikat == null || _sertifikat!['id'] == null) return;
    
    final int sertifikatId = _sertifikat!['id'];
    final urlStr = 'http://127.0.0.1:8000/cetak-sertifikat/$sertifikatId';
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
          SnackBar(content: Text('Gagal membuka sertifikat: $e')),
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
    const lightGrey = Color(0xFFF0F9FF);

    final String statusPengajuan = _sertifikat != null 
        ? (_sertifikat!['status_pengajuan'] ?? 'pending').toString().toLowerCase()
        : 'belum_diajukan';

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
          'Sertifikat Magang',
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.bold,
            color: accentColor,
            fontSize: 18,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(primaryColor)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Icon header
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.04),
                            blurRadius: 15,
                            spreadRadius: 2,
                          )
                        ],
                      ),
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        size: 72,
                        color: statusPengajuan == 'approved' || statusPengajuan == 'setuju'
                            ? const Color(0xFF10B981)
                            : (statusPengajuan == 'pending' ? const Color(0xFFF59E0B) : primaryColor),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Center(
                    child: Text(
                      'Sertifikat Kelulusan Magang',
                      style: GoogleFonts.roboto(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        'Diberikan kepada mahasiswa/siswa yang telah berhasil menyelesaikan periode magang di PT. Media Balai Nusa.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 1. KONDISI: STATUS MAGANG BELUM DITERIMA
                  if (_statusMagang.toLowerCase() != 'diterima') ...[
                    _buildStatusCard(
                      icon: Icons.lock_outline_rounded,
                      color: const Color(0xFFEF4444),
                      title: 'Akses Pengajuan Terkunci',
                      message: 'Status pendaftaran magang Anda belum DITERIMA. Anda baru dapat mengajukan sertifikat kelulusan setelah resmi diterima dan menyelesaikan seluruh masa magang.',
                    ),
                  ]
                  // 2. KONDISI: BELUM MENGAJUKAN SERTIFIKAT
                  else if (statusPengajuan == 'belum_diajukan') ...[
                    _buildStatusCard(
                      icon: Icons.card_membership_rounded,
                      color: primaryColor,
                      title: 'Belum Ada Pengajuan',
                      message: 'Anda belum mengajukan sertifikat kelulusan magang. Jika Anda telah menyelesaikan seluruh kewajiban magang, silakan klik tombol di bawah untuk mengajukan.',
                    ),
                    const SizedBox(height: 24),
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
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
                        onPressed: _isSubmitting ? null : _handleAjukan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(
                                'Ajukan Sertifikat',
                                style: GoogleFonts.roboto(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ]
                  // 3. KONDISI: PENGAJUAN PENDING (MENUNGGU PERSETUJUAN ADMIN)
                  else if (statusPengajuan == 'pending') ...[
                    _buildStatusCard(
                      icon: Icons.hourglass_empty_rounded,
                      color: const Color(0xFFF59E0B),
                      title: 'Menunggu Persetujuan Admin',
                      message: 'Pengajuan sertifikat Anda berhasil dikirim ke Admin dan sedang ditinjau. Silakan periksa kembali halaman ini secara berkala.',
                    ),
                  ]
                  // 4. KONDISI: DISETUJUI / APPROVED
                  else if (statusPengajuan == 'approved' || statusPengajuan == 'setuju') ...[
                    _buildStatusCard(
                      icon: Icons.verified_rounded,
                      color: const Color(0xFF10B981),
                      title: 'Sertifikat Telah Terbit!',
                      message: 'Selamat! Sertifikat kelulusan magang Anda telah diterbitkan oleh Admin. Silakan klik tombol di bawah ini untuk melihat dan mencetak sertifikat.',
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _handleCetak,
                      icon: const Icon(Icons.print_rounded, color: Colors.white),
                      label: Text(
                        'Cetak / Unduh PDF',
                        style: GoogleFonts.roboto(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ]
                  // 5. KONDISI: DITOLAK
                  else if (statusPengajuan == 'rejected' || statusPengajuan == 'tolak') ...[
                    _buildStatusCard(
                      icon: Icons.cancel_outlined,
                      color: const Color(0xFFEF4444),
                      title: 'Pengajuan Ditolak',
                      message: 'Pengajuan sertifikat Anda ditolak oleh Admin. Silakan hubungi Pembimbing Lapangan Anda untuk informasi lebih lanjut.',
                    ),
                  ]
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    const primaryColor = Color(0xFF3CB9E0);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryColor.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.02),
            blurRadius: 15,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(
              fontSize: 13,
              color: const Color(0xFF64748B),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
