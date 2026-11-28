import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'absensi_page.dart';
import 'laporan_page.dart';
import 'tambah_laporan_page.dart';
import 'sertifikat_page.dart';
import 'ajukan_izin_page.dart';
import 'chat_page.dart';
import 'edit_profile_page.dart';
import 'change_password_page.dart';
import 'notification_service.dart';
import 'notifications_list_page.dart';
import 'scan_qr_absensi_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0; // 0: Beranda, 1: Profil
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _pendaftaran;
  Map<String, dynamic>? _absenHariIni;
  String _statusMagang = 'loading';
  int _totalKehadiran = 0;
  int _totalLaporan = 0;
  int _hadirBulanIni = 0;
  int _izinBulanIni = 0;
  int _laporanBulanIni = 0;
  bool _isLoading = true;
  List<dynamic> _recentActivity = [];

  int _unreadNotificationsCount = 0;

  // Brand Palette (Astro Net)
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _primaryDark = Color(0xFF0369A1);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _sectionDivider = Color(0xFFF1F5F9);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _softTint = Color(0xFFF0F9FF);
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
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });

    final user = await ApiService.getUser();
    if (user == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      }
      return;
    }

    setState(() {
      _user = user;
    });

    try {
      final statusRes = await ApiService.getUserStatus();
      final absensiRes = await ApiService.getAbsensi();
      final laporanRes = await ApiService.getLaporan();
      final unread = await NotificationService.getUnreadCount();

      final now = DateTime.now();
      final currentYearMonth =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      bool hasLaporanToday = false;

      if (mounted) {
        setState(() {
          if (statusRes['status'] == 'success' &&
              statusRes['data']['pendaftaran'] != null) {
            _pendaftaran = statusRes['data']['pendaftaran'];
            _statusMagang = _pendaftaran!['status_pendaftaran'] ?? 'pending';
          } else {
            _statusMagang = 'belum mendaftar';
          }

          if (absensiRes['status'] == 'success' && absensiRes['data'] != null) {
            _absenHariIni = absensiRes['data']['absen_hari_ini'];
            if (absensiRes['data']['riwayat'] != null) {
              final riwayat = absensiRes['data']['riwayat'] as List;
              _totalKehadiran = riwayat.length;
              _hadirBulanIni = riwayat.where((r) {
                final tgl = (r['tgl_absen'] ?? '').toString();
                final st = (r['status'] ?? '').toString().toLowerCase();
                return tgl.startsWith(currentYearMonth) &&
                    (st == 'hadir' || st == 'terlambat');
              }).length;
              _izinBulanIni = riwayat.where((r) {
                final tgl = (r['tgl_absen'] ?? '').toString();
                final st = (r['status'] ?? '').toString().toLowerCase();
                return tgl.startsWith(currentYearMonth) &&
                    (st == 'izin' || st == 'sakit');
              }).length;
            }
          }

          if (laporanRes['status'] == 'success' && laporanRes['data'] != null) {
            final list = laporanRes['data'] as List;
            _totalLaporan = list.length;
            _laporanBulanIni = list.where((l) {
              final tgl = (l['tanggal'] ?? '').toString();
              return tgl.startsWith(currentYearMonth);
            }).length;
            hasLaporanToday = list.any((l) {
              final tgl = (l['tanggal'] ?? '').toString();
              return tgl.startsWith(todayStr);
            });
            _recentActivity = list.take(5).toList();
          }

          _unreadNotificationsCount = unread;
          _isLoading = false;
        });

        // Cek dan tampilkan pengingat laporan harian (maks 1x per hari jika belum mengisi)
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final triggered =
              await NotificationService.checkAndTriggerDailyReportReminder(
            context,
            hasSubmittedToday: hasLaporanToday,
            isInternshipActive: _statusMagang.toLowerCase() == 'diterima',
          );
          if (triggered && mounted) {
            final updatedUnread = await NotificationService.getUnreadCount();
            if (mounted) {
              setState(() => _unreadNotificationsCount = updatedUnread);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  double _getProgressPercent() {
    if (_pendaftaran == null) return 0.0;
    try {
      final start = DateTime.parse(_pendaftaran!['dari_tanggal']);
      final end = DateTime.parse(_pendaftaran!['sampai_tanggal']);
      final now = DateTime.now();
      if (now.isBefore(start)) return 0.0;
      if (now.isAfter(end)) return 1.0;
      final totalDays = end.difference(start).inDays;
      final elapsedDays = now.difference(start).inDays;
      if (totalDays <= 0) return 0.0;
      return (elapsedDays / totalDays).clamp(0.0, 1.0);
    } catch (_) {
      return 0.0;
    }
  }

  int _getRemainingDays() {
    if (_pendaftaran == null) return 0;
    try {
      final end = DateTime.parse(_pendaftaran!['sampai_tanggal']);
      final now = DateTime.now();
      if (now.isAfter(end)) return 0;
      return end.difference(now).inDays;
    } catch (_) {
      return 0;
    }
  }

  int _getElapsedDays() {
    if (_pendaftaran == null) return 0;
    try {
      final start = DateTime.parse(_pendaftaran!['dari_tanggal']);
      final now = DateTime.now();
      if (now.isBefore(start)) return 0;
      return now.difference(start).inDays + 1;
    } catch (_) {
      return 0;
    }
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

  String _formatJam(dynamic jamRaw) {
    if (jamRaw == null) return '--:--';
    final s = jamRaw.toString().trim();
    if (s.isEmpty || s == '-') return '--:--';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  Future<void> _handleLogout() async {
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
          'Keluar Aplikasi',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: _textPrimary,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin keluar dari akun Anda?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            color: _textSecondary,
          ),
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
              Navigator.pop(context);
              await ApiService.clearAuthData();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _dangerText,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'Keluar',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showInternshipInfo() {
    if (_pendaftaran == null) {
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
            'Informasi Magang',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w700,
              fontSize: 17,
              color: _textPrimary,
            ),
          ),
          content: Text(
            'Anda belum memiliki data pendaftaran magang yang aktif.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              color: _textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Tutup',
                style: GoogleFonts.plusJakartaSans(
                  color: _primaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
      return;
    }

    final String univ = _pendaftaran!['universitas'] ?? '-';
    final String jurusan = _pendaftaran!['jurusan'] ?? '-';
    final String prodi = _pendaftaran!['prodi'] ?? '-';
    final String start = _pendaftaran!['dari_tanggal'] ?? '-';
    final String end = _pendaftaran!['sampai_tanggal'] ?? '-';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.52,
        maxChildSize: 0.72,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Informasi Magang',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _borderColor),
              const SizedBox(height: 8),
              _buildModernInfoRow(
                  Icons.business_outlined, 'Sekolah / Instansi', univ),
              _buildModernInfoRow(
                  Icons.account_tree_outlined, 'Jurusan', jurusan),
              _buildModernInfoRow(
                  Icons.workspace_premium_outlined, 'Kompetensi Keahlian', prodi),
              _buildModernInfoRow(
                  Icons.date_range_outlined, 'Tanggal Mulai', start),
              _buildModernInfoRow(
                  Icons.event_available_outlined, 'Tanggal Selesai', end),
              const SizedBox(height: 20),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Tutup',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: _textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: _textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    color: _textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openChatWithMentor() async {
    final res = await ApiService.getSiswaMentor();
    if (!mounted) return;
    if (res['status'] == 'success' && res['data'] != null) {
      final mentor = res['data'];
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(
            partnerId: mentor['id'],
            partnerName: (mentor['name'] ?? 'Pembimbing Lapangan').toString(),
            partnerSubtitle: 'Pembimbing Lapangan',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res['message'] ?? 'Pembimbing lapangan belum tersedia.',
            style: GoogleFonts.plusJakartaSans(),
          ),
          backgroundColor: _dangerText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAboutApp() {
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
          'Tentang Aplikasi',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: _textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'E-Magang PT Media Balai Nusa (Astro Net) v1.0.0',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aplikasi manajemen magang untuk presensi QR, pelaporan kegiatan harian, pengajuan izin, dan sertifikat magang.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                height: 1.5,
                color: _textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Tutup',
              style: GoogleFonts.plusJakartaSans(
                color: _primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openScanQr() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ScanQrAbsensiPage(),
      ),
    ).then((_) => _loadDashboardData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          _currentIndex == 1 ? const Color(0xFFF8FAFC) : const Color(0xFFF1F5F9),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              color: _primaryColor,
              child: _currentIndex == 0
                  ? _buildHomeView()
                  : _buildAccountView(),
            ),
      // Tombol Bulat Biru-Cyan Menonjol di Tengah: Presensi
      floatingActionButton: _isLoading
          ? null
          : Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF0369A1),
                    Color(0xFF0284C7),
                    Color(0xFF38BDF8),
                  ],
                  stops: [0.0, 0.55, 1.0],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withOpacity(0.32),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: FloatingActionButton(
                onPressed: _openScanQr,
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation: 0,
                highlightElevation: 0,
                shape: const CircleBorder(),
                tooltip: 'Pindai Presensi QR',
                child: const Icon(Icons.qr_code_scanner_rounded, size: 28),
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      // Bottom Navigation 5 Slot (Beranda | Laporan | [QR] | Chat | Profil)
      bottomNavigationBar: _isLoading
          ? null
          : Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: _borderColor, width: 1),
                ),
              ),
              child: BottomAppBar(
                color: _surfaceColor,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                padding: EdgeInsets.zero,
                height: 64,
                shape: const CircularNotchedRectangle(),
                notchMargin: 6,
                child: Row(
                  children: [
                    Expanded(
                      child: _buildNavSlot(
                        icon: _currentIndex == 0
                            ? Icons.home_rounded
                            : Icons.home_outlined,
                        label: 'Beranda',
                        active: _currentIndex == 0,
                        onTap: () => setState(() => _currentIndex = 0),
                      ),
                    ),
                    Expanded(
                      child: _buildNavSlot(
                        icon: Icons.description_outlined,
                        label: 'Laporan',
                        active: false,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const LaporanPage()),
                          ).then((_) => _loadDashboardData());
                        },
                      ),
                    ),
                    // Ruang tengah untuk tombol QR + label kecil di bawahnya
                    Expanded(
                      child: GestureDetector(
                        onTap: _openScanQr,
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'Presensi',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: _primaryColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildNavSlot(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Chat',
                        active: false,
                        onTap: _openChatWithMentor,
                      ),
                    ),
                    Expanded(
                      child: _buildNavSlot(
                        icon: _currentIndex == 1
                            ? Icons.person_rounded
                            : Icons.person_outline_rounded,
                        label: 'Profil',
                        active: _currentIndex == 1,
                        onTap: () => setState(() => _currentIndex = 1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildNavSlot({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 22,
            color: active ? _primaryColor : _textSecondary,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? _primaryColor : _textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ─── BERANDA (HRIS MODERN • ASTRO NET 60-30-10) ──────────
  Widget _buildHomeView() {
    final String displayName =
        _capitalizeName((_user?['name'] ?? 'Siswa').toString());
    final String initial =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S';

    final double progress = _getProgressPercent();
    final int remaining = _getRemainingDays();
    final int elapsed = _getElapsedDays();

    String statusSubtitle;
    if (_statusMagang.toLowerCase() == 'diterima' && elapsed > 0) {
      statusSubtitle = 'PT Media Balai Nusa • Hari ke-$elapsed';
    } else if (_statusMagang.toLowerCase() == 'diterima') {
      statusSubtitle = 'PT Media Balai Nusa • Magang Aktif';
    } else if (_statusMagang.toLowerCase() == 'pending' ||
        _statusMagang.toLowerCase() == 'proses') {
      statusSubtitle = 'PT Media Balai Nusa • Menunggu Verifikasi';
    } else {
      statusSubtitle = 'PT Media Balai Nusa • Belum Terdaftar';
    }

    final String todayLabel =
        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());
    final String jamMasuk = _formatJam(_absenHariIni?['jam_masuk']);
    final String jamPulang = _formatJam(_absenHariIni?['jam_keluar']);
    final String statusHariIni =
        (_absenHariIni?['status'] ?? 'Belum Absen').toString();

    final double topPadding = MediaQuery.of(context).padding.top;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. HEADER BIRU BERTEKSTUR + 2. KARTU ABSENSI MENUMPUK
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Header Biru-Cyan Gradasi + Aksen Kotak Piksel
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 78),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF0369A1),
                        Color(0xFF0284C7),
                        Color(0xFF38BDF8),
                      ],
                      stops: [0.0, 0.55, 1.0],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -6,
                        right: -4,
                        child: _buildHomePixelAccent(),
                      ),
                      Row(
                        children: [
                          // Avatar Inisial
                          InkWell(
                            onTap: () => setState(() => _currentIndex = 1),
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.22),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.45),
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                initial,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Nama + Status Magang
                          Expanded(
                            child: InkWell(
                              onTap: _showInternshipInfo,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayName,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    statusSubtitle,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: Colors.white.withOpacity(0.9),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Ikon Notifikasi Putih
                          InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const NotificationsListPage()),
                              ).then((_) => _loadDashboardData());
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(
                                    Icons.notifications_none_rounded,
                                    color: Colors.white,
                                    size: 25,
                                  ),
                                  if (_unreadNotificationsCount > 0)
                                    Positioned(
                                      right: -2,
                                      top: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(
                                          color: _dangerText,
                                          shape: BoxShape.circle,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        child: Text(
                                          '$_unreadNotificationsCount',
                                          style: GoogleFonts.plusJakartaSans(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 2. KARTU ABSENSI MENUMPUK (Overlapping Card)
              Container(
                margin: EdgeInsets.fromLTRB(16, topPadding + 82, 16, 0),
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const AbsensiPage()),
                      ).then((_) => _loadDashboardData());
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Tanggal Hari Ini, Jadwal & Status Badge
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 13.5,
                                          color: _primaryColor,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            todayLabel,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: _textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Jadwal: 08:00 – 17:00 WIB',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        color: _textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildAttendanceStatusPill(statusHariIni),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Jam Masuk & Jam Pulang dalam kotak lembut bg-slate-50
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFF1F5F9)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.login_rounded,
                                            size: 14,
                                            color: Color(0xFF10B981),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Jam Masuk',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              color: _textSecondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        jamMasuk,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: jamMasuk == '--:--'
                                              ? const Color(0xFF94A3B8)
                                              : _textPrimary,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFF1F5F9)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.logout_rounded,
                                            size: 14,
                                            color: Color(0xFFF59E0B),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Jam Pulang',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              color: _textSecondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        jamPulang,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: jamPulang == '--:--'
                                              ? const Color(0xFF94A3B8)
                                              : _textPrimary,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 10),

                          // Progress Bar Tipis Masa Magang
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Masa Magang • $_totalKehadiran hari hadir',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${(progress * 100).toInt()}% ($remaining hr lagi)',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: _primaryColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 5,
                              backgroundColor: _sectionDivider,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  _primaryColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // 3. KARTU 4 MENU UTAMA GAYA HRIS (WARNA DUOTONE LEMBUT)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor.withOpacity(0.7)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.edit_note_rounded,
                    label: 'Laporan',
                    iconColor: const Color(0xFF0284C7),
                    bgColor: const Color(0xFFE0F2FE),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const LaporanPage()),
                      ).then((_) => _loadDashboardData());
                    },
                  ),
                ),
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.event_busy_outlined,
                    label: 'Ajukan Izin',
                    iconColor: const Color(0xFFD97706),
                    bgColor: const Color(0xFFFEF3C7),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const AjukanIzinPage()),
                      ).then((_) => _loadDashboardData());
                    },
                  ),
                ),
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Chat Mentor',
                    iconColor: const Color(0xFF059669),
                    bgColor: const Color(0xFFD1FAE5),
                    onTap: _openChatWithMentor,
                  ),
                ),
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.workspace_premium_outlined,
                    label: 'Sertifikat',
                    iconColor: const Color(0xFF7C3AED),
                    bgColor: const Color(0xFFEDE9FE),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SertifikatPage()),
                      ).then((_) => _loadDashboardData());
                    },
                  ),
                ),
              ],
            ),
          ),

          // 4. KARTU "RINGKASAN BULAN INI" (ANGKA SEMANTIK)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor.withOpacity(0.7)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Bulan Ini',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildMonthlySummaryItem(
                          label: 'Hadir',
                          value: '$_hadirBulanIni',
                          valueColor: _successText,
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      Expanded(
                        child: _buildMonthlySummaryItem(
                          label: 'Izin',
                          value: '$_izinBulanIni',
                          valueColor: _warningText,
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      Expanded(
                        child: _buildMonthlySummaryItem(
                          label: 'Laporan',
                          value: '$_laporanBulanIni',
                          valueColor: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 5. KARTU "LAPORAN TERBARU"
          Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor.withOpacity(0.7)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Laporan Terbaru',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const LaporanPage()),
                        ).then((_) => _loadDashboardData());
                      },
                      child: Text(
                        'Lihat Semua ($_totalLaporan)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_recentActivity.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: _softTint,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            color: _primaryColor,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada laporan hari ini',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Dokumentasikan kegiatan magangmu langsung lewat kamera.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            color: _textSecondary,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const TambahLaporanPage(),
                              ),
                            ).then((_) => _loadDashboardData());
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _softTint,
                            foregroundColor: _primaryColor,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Buat Laporan',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: _recentActivity.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final act = _recentActivity[index];
                      final status =
                          (act['status'] ?? 'pending').toString().toLowerCase();

                      Color badgeText = _warningText;
                      Color badgeBg = _warningBg;
                      String badgeLabel = 'Menunggu';

                      if (status == 'approved' || status == 'setuju') {
                        badgeText = _successText;
                        badgeBg = _successBg;
                        badgeLabel = 'Disetujui';
                      } else if (status == 'rejected' || status == 'tolak') {
                        badgeText = _dangerText;
                        badgeBg = _dangerBg;
                        badgeLabel = 'Ditolak';
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: _softTint,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.description_outlined,
                                color: _primaryColor,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (act['kegiatan'] ?? '').toString(),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                      color: _textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    (act['tanggal'] ?? '').toString(),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: _textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: Text(
                                badgeLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  color: badgeText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomePixelAccent() {
    return SizedBox(
      width: 90,
      height: 90,
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: List.generate(9, (i) {
          final visible =
              i == 1 || i == 2 || i == 4 || i == 5 || i == 7 || i == 8;
          return Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: visible
                  ? Colors.white.withOpacity(0.10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMonthlySummaryItem({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceStatusPill(String status) {
    final s = status.toLowerCase();
    Color textCol = _textSecondary;
    Color bgCol = _sectionDivider;

    if (s == 'hadir') {
      textCol = _successText;
      bgCol = _successBg;
    } else if (s == 'terlambat' || s == 'izin' || s == 'sakit') {
      textCol = _warningText;
      bgCol = _warningBg;
    } else if (s == 'alfa' || s == 'alpa') {
      textCol = _dangerText;
      bgCol = _dangerBg;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgCol,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        status,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textCol,
        ),
      ),
    );
  }

  Widget _buildQuickMenuItem({
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ─── PROFIL (ASTRO NET • GAYA BERANDA) ───────────────────
  Widget _buildAccountView() {
    final String name =
        _capitalizeName((_user?['name'] ?? 'Siswa').toString());
    final String email = (_user?['email'] ?? '-').toString();
    final String nis = (_user?['nim'] ?? '-').toString();
    final String rawInstansi = (_pendaftaran?['universitas'] ??
            _pendaftaran?['asal_sekolah'] ??
            '-')
        .toString();
    final String instansi =
        rawInstansi.trim().isEmpty || rawInstansi == '-' ? '-' : rawInstansi;
    final String statusBadgeLabel = _statusMagang.toLowerCase() == 'diterima'
        ? 'Siswa Magang • Aktif'
        : 'Siswa Magang • ${_capitalizeName(_statusMagang)}';
    final double topPadding = MediaQuery.of(context).padding.top;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. HEADER BIRU MENYATU + 2. KARTU RINGKAS MENUMPUK
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(20, topPadding + 22, 20, 56),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_primaryColor, _primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Aksen kotak piksel samar (opacity 8%) pojok kanan atas
                      Positioned(
                        top: -6,
                        right: -4,
                        child: _buildProfilePixelAccent(),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.22),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.45),
                                width: 1.8,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'S',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.85),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(50),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.22),
                                    ),
                                  ),
                                  child: Text(
                                    statusBadgeLabel,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Overlapping Info Strip Card (NIS & Instansi/Sekolah)
              Positioned(
                left: 16,
                right: 16,
                bottom: -34,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: _surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF1F5F9)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withOpacity(0.06),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NIS',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: _textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                nis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const VerticalDivider(
                          width: 24,
                          thickness: 1,
                          color: _borderColor,
                        ),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sekolah / Instansi',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: _textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                instansi,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 46),

          // 3. GRUP MENU: PENGATURAN AKUN (KARTU TERPISAH)
          _buildProfileSectionHeader('Pengaturan Akun'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor.withOpacity(0.8)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                children: [
                  _buildFlatAccountItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profil',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              EditProfilePage(user: _user ?? {}),
                        ),
                      ).then((value) {
                        if (value == true) _loadDashboardData();
                      });
                    },
                  ),
                  const Divider(
                      height: 1, indent: 68, color: Color(0xFFF1F5F9)),
                  _buildFlatAccountItem(
                    icon: Icons.lock_outline_rounded,
                    title: 'Ubah Kata Sandi',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const ChangePasswordPage()),
                      );
                    },
                  ),
                  const Divider(
                      height: 1, indent: 68, color: Color(0xFFF1F5F9)),
                  _buildFlatAccountItem(
                    icon: Icons.school_outlined,
                    title: 'Informasi Pendaftaran Magang',
                    onTap: _showInternshipInfo,
                  ),
                ],
              ),
            ),
          ),

          // 4. GRUP MENU: APLIKASI (KARTU TERPISAH)
          _buildProfileSectionHeader('Aplikasi'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor.withOpacity(0.8)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                children: [
                  _buildFlatAccountItem(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang Aplikasi',
                    onTap: _showAboutApp,
                  ),
                  const Divider(
                      height: 1, indent: 68, color: Color(0xFFF1F5F9)),
                  _buildFlatAccountItem(
                    icon: Icons.logout_rounded,
                    title: 'Keluar Dari Akun',
                    color: _dangerText,
                    iconBgColor: _dangerBg,
                    showChevron: false,
                    onTap: _handleLogout,
                  ),
                ],
              ),
            ),
          ),

          // 5. FOOTER VERSI
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Astro Net Portal • Versi 1.0.0',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePixelAccent() {
    return SizedBox(
      width: 78,
      height: 78,
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: List.generate(9, (i) {
          final visible = i == 1 || i == 2 || i == 4 || i == 5 || i == 8;
          return Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              color: visible
                  ? Colors.white.withOpacity(0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildProfileSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: _textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildFlatAccountItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = _textPrimary,
    Color? iconBgColor,
    bool showChevron = true,
  }) {
    final bool isDefault = color == _textPrimary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconBgColor ?? _softTint,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          color: isDefault ? _primaryColor : color,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      trailing: showChevron
          ? const Icon(Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8), size: 20)
          : null,
      onTap: onTap,
    );
  }
}
