import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'pembimbing_laporan_detail_page.dart';
import 'pembimbing_absensi_detail_page.dart';
import 'edit_profile_page.dart';
import 'change_password_page.dart';
import 'notification_service.dart';
import 'notifications_list_page.dart';

class PembimbingDashboardPage extends StatefulWidget {
  const PembimbingDashboardPage({super.key});

  @override
  State<PembimbingDashboardPage> createState() =>
      _PembimbingDashboardPageState();
}

class _PembimbingDashboardPageState extends State<PembimbingDashboardPage> {
  int _currentIndex = 0; // 0: Beranda, 1: Absensi, 2: Profil
  bool _isLoading = true;

  Map<String, dynamic>? _pembimbing;
  Map<String, dynamic> _stats = {
    'total_mahasiswa': 0,
    'total_laporan': 0,
    'menunggu_acc': 0
  };
  List<dynamic> _mahasiswaList = [];
  List<dynamic> _absensiList = [];
  int _unreadNotificationsCount = 0;

  // Astro Net Brand Palette
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _primaryDark = Color(0xFF0369A1);
  static const Color _bgColor = Color(0xFFF8FAFC);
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
    _loadAllData();
  }

  Future<void> _loadAllData() async {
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
      _pembimbing = user;
    });

    try {
      final dashRes = await ApiService.getPembimbingDashboard();
      final absRes = await ApiService.getMonitoringAbsensi();
      final unread = await NotificationService.getUnreadCount();

      if (mounted) {
        setState(() {
          if (dashRes['status'] == 'success') {
            _stats = dashRes['data']['stats'] ?? _stats;
            _mahasiswaList = dashRes['data']['mahasiswa'] ?? [];
          }
          if (absRes['status'] == 'success') {
            _absensiList = absRes['data'] ?? [];
          }
          _unreadNotificationsCount = unread;
          _isLoading = false;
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

  String _capitalizeWords(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '-') return '-';
    return trimmed.split(RegExp(r'\s+')).map((w) {
      if (w.isEmpty) return '';
      final lower = w.toLowerCase();
      if (lower == 'smk' || lower == 'smkn' || lower == 'pt' || lower == 'pt.') {
        return w.toUpperCase();
      }
      if (RegExp(r'^smkn\d+$').hasMatch(lower)) {
        return 'SMKN ${lower.substring(4)}';
      }
      return '${w[0].toUpperCase()}${w.substring(1)}';
    }).join(' ');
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
            fontSize: 16.5,
            color: _textPrimary,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin keluar dari akun Pembimbing Sekolah?',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: _dangerText,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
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
            child: Text(
              'Keluar',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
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
            fontSize: 16.5,
            color: _textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'E-Magang PT Media Balai Nusa (Astro Net)',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Portal Pembimbing Sekolah untuk memvalidasi (ACC) laporan harian siswa dan memantau rekap kehadiran selama periode magang.',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _currentIndex == 0
          ? const Color(0xFFF1F5F9)
          : (_currentIndex == 2 ? const Color(0xFFF8FAFC) : _surfaceColor),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadAllData,
              color: _primaryColor,
              child: _currentIndex == 0
                  ? _buildDashboardView()
                  : (_currentIndex == 1
                      ? _buildAbsensiView()
                      : _buildAccountView()),
            ),
      // Docked Bottom Navigation Bar 3 Tab Datar (Beranda | Absensi | Profil)
      bottomNavigationBar: _isLoading
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: _surfaceColor,
                border: Border(
                  top: BorderSide(color: _borderColor, width: 1),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 64,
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
                          icon: _currentIndex == 1
                              ? Icons.co_present_rounded
                              : Icons.co_present_outlined,
                          label: 'Absensi',
                          active: _currentIndex == 1,
                          onTap: () => setState(() => _currentIndex = 1),
                        ),
                      ),
                      Expanded(
                        child: _buildNavSlot(
                          icon: _currentIndex == 2
                              ? Icons.person_rounded
                              : Icons.person_outline_rounded,
                          label: 'Profil',
                          active: _currentIndex == 2,
                          onTap: () => setState(() => _currentIndex = 2),
                        ),
                      ),
                    ],
                  ),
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
              fontSize: 11,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? _primaryColor : _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 0: BERANDA PEMBIMBING SEKOLAH ────────────────────
  Widget _buildDashboardView() {
    final String name = _capitalizeWords(
        (_pembimbing?['name'] ?? 'Pembimbing Sekolah').toString());
    final String initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';
    final double topPadding = MediaQuery.of(context).padding.top;

    final int totalSiswa =
        int.tryParse((_stats['total_mahasiswa'] ?? 0).toString()) ?? 0;
    final int totalLaporan =
        int.tryParse((_stats['total_laporan'] ?? 0).toString()) ?? 0;
    final int menungguAcc =
        int.tryParse((_stats['menunggu_acc'] ?? 0).toString()) ?? 0;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header Menyatu + Overlapping Card 3 Kolom Angka
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                child: Container(
                  width: double.infinity,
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
                        right: -8,
                        top: topPadding - 6,
                        child: _buildPixelAccent(),
                      ),
                      Padding(
                        padding:
                            EdgeInsets.fromLTRB(20, topPadding + 16, 20, 70),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => setState(() => _currentIndex = 2),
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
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
                                    'PT Media Balai Nusa • Pembimbing Sekolah',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: Colors.white.withOpacity(0.88),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const NotificationsListPage()),
                                ).then((_) => _loadAllData());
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
                                      size: 24,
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
                                            minWidth: 15,
                                            minHeight: 15,
                                          ),
                                          child: Text(
                                            '$_unreadNotificationsCount',
                                            style: GoogleFonts.plusJakartaSans(
                                              color: Colors.white,
                                              fontSize: 8.5,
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
                      ),
                    ],
                  ),
                ),
              ),

              // Overlapping Card: 3 Kolom Angka Sejajar
              Container(
                margin: EdgeInsets.fromLTRB(16, topPadding + 82, 16, 0),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: [
                    BoxShadow(
                      color: _textPrimary.withOpacity(0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildOverlapStatItem(
                          value: '$totalSiswa',
                          label: 'Total Siswa',
                          color: _primaryColor,
                        ),
                      ),
                      const VerticalDivider(
                          width: 1, thickness: 1, color: _borderColor),
                      Expanded(
                        child: _buildOverlapStatItem(
                          value: '$totalLaporan',
                          label: 'Total Laporan',
                          color: _successText,
                        ),
                      ),
                      const VerticalDivider(
                          width: 1, thickness: 1, color: _borderColor),
                      Expanded(
                        child: _buildOverlapStatItem(
                          value: '$menungguAcc',
                          label: 'Menunggu ACC',
                          color: _warningText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Kartu Daftar Siswa Bimbingan
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor.withOpacity(0.7)),
              boxShadow: [
                BoxShadow(
                  color: _textPrimary.withOpacity(0.03),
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
                      'Daftar Siswa Bimbingan',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: _softTint,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        '${_mahasiswaList.length} Siswa',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_mahasiswaList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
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
                          child: const Icon(Icons.people_outline_rounded,
                              color: _primaryColor, size: 24),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada siswa yang dibimbing',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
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
                    padding: EdgeInsets.zero,
                    itemCount: _mahasiswaList.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final student = _mahasiswaList[index];
                      final String sName =
                          _capitalizeWords((student['name'] ?? '').toString());
                      final String nim = (student['nim'] ?? '-').toString();
                      final int pendingReports =
                          student['pending_reports'] ?? 0;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE0F2FE),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                sName.isNotEmpty
                                    ? sName[0].toUpperCase()
                                    : 'S',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sName,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: _textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(
                                        'NIS: $nim',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.5,
                                          color: _textSecondary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (pendingReports > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: _warningBg,
                                            borderRadius:
                                                BorderRadius.circular(50),
                                          ),
                                          child: Text(
                                            '$pendingReports Pending',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: _warningText,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        PembimbingLaporanDetailPage(
                                      studentId: student['id'],
                                      studentName: sName,
                                    ),
                                  ),
                                ).then((_) => _loadAllData());
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _softTint,
                                foregroundColor: _primaryColor,
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                'Laporan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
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

  // ─── TAB 1: MONITORING ABSENSI ────────────────────────────
  Widget _buildAbsensiView() {
    final double topPadding = MediaQuery.of(context).padding.top;

    return Container(
      color: _bgColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 14),
            decoration: const BoxDecoration(
              color: _surfaceColor,
              border: Border(bottom: BorderSide(color: _borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monitoring Absensi Siswa',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pantau status kehadiran harian dan riwayat absensi siswa bimbingan.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _absensiList.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(32, 80, 32, 40),
                    children: [
                      Center(
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: const BoxDecoration(
                            color: _sectionDivider,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.calendar_today_outlined,
                              color: _textSecondary, size: 26),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Belum ada data absensi',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  )
                : Container(
                    color: _surfaceColor,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _absensiList.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: _borderColor),
                      itemBuilder: (context, index) {
                        final item = _absensiList[index];
                        final String sName =
                            _capitalizeWords((item['name'] ?? '').toString());
                        final String nim = (item['nim'] ?? '-').toString();
                        final bool sudahAbsen = item['sudah_absen'] ?? false;
                        final absen = item['absen_hari_ini'];

                        String statusLabel = 'Belum Absen';
                        Color statusText = _textSecondary;
                        Color statusBg = _sectionDivider;
                        String jamMasuk = '--:--';
                        String jamKeluar = '--:--';

                        if (sudahAbsen && absen != null) {
                          final jm = (absen['jam_masuk'] ?? '').toString();
                          final jk = (absen['jam_keluar'] ?? '').toString();
                          jamMasuk = jm.length >= 5 ? jm.substring(0, 5) : '--:--';
                          jamKeluar = jk.length >= 5 ? jk.substring(0, 5) : '--:--';
                          if (absen['jam_keluar'] != null) {
                            statusLabel = 'Selesai';
                            statusText = _successText;
                            statusBg = _successBg;
                          } else {
                            statusLabel = 'Hadir';
                            statusText = _primaryColor;
                            statusBg = _softTint;
                          }
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: _softTint,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  sName.isNotEmpty
                                      ? sName[0].toUpperCase()
                                      : 'S',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sName,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: _textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'NIS/NIM: $nim • $jamMasuk - $jamKeluar',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        color: _textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: statusText,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              PembimbingAbsensiDetailPage(
                                            studentId: item['id'],
                                            studentName: sName,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      'Riwayat >',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: _primaryColor,
                                      ),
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
          ),
        ],
      ),
    );
  }

  // ─── TAB 2: PROFIL (ASTRO NET • HRIS MODERN) ─────────────
  Widget _buildAccountView() {
    final String name = _capitalizeWords(
        (_pembimbing?['name'] ?? 'Pembimbing Sekolah').toString());
    final String email = (_pembimbing?['email'] ?? '-').toString();
    final int totalSiswa =
        int.tryParse((_stats['total_mahasiswa'] ?? _mahasiswaList.length).toString()) ??
            _mahasiswaList.length;
    final double topPadding = MediaQuery.of(context).padding.top;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                        child: _buildPixelAccent(),
                      ),
                      Row(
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
                              name.isNotEmpty ? name[0].toUpperCase() : 'P',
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
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.86),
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
                                    'Pembimbing Sekolah • Aktif',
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
                        color: _textPrimary.withOpacity(0.06),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mitra Magang',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'PT Media Balai Nusa',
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
                            width: 24, thickness: 1, color: _borderColor),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bimbingan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$totalSiswa Siswa',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _primaryColor,
                                ),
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
          _buildSectionHeader('Pengaturan Akun'),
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
                  _buildFlatMenuItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profil',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              EditProfilePage(user: _pembimbing ?? {}),
                        ),
                      ).then((val) {
                        if (val == true) _loadAllData();
                      });
                    },
                  ),
                  const Divider(
                      height: 1, indent: 68, color: Color(0xFFF1F5F9)),
                  _buildFlatMenuItem(
                    icon: Icons.lock_outline_rounded,
                    title: 'Ubah Kata Sandi',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ChangePasswordPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          _buildSectionHeader('Aplikasi'),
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
                  _buildFlatMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang Aplikasi',
                    onTap: _showAboutApp,
                  ),
                  const Divider(
                      height: 1, indent: 68, color: Color(0xFFF1F5F9)),
                  _buildFlatMenuItem(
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

  Widget _buildPixelAccent() {
    return SizedBox(
      width: 90,
      height: 90,
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: List.generate(9, (i) {
          final visible = i == 1 || i == 2 || i == 4 || i == 5 || i == 8;
          return Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: visible
                  ? Colors.white.withOpacity(0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildOverlapStatItem({
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: _textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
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

  Widget _buildFlatMenuItem({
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
