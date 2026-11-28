import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'edit_profile_page.dart';
import 'change_password_page.dart';
import 'chat_contacts_page.dart';
import 'chat_page.dart';
import 'pembimbing_lapangan_qr_page.dart';

class PembimbingLapanganDashboardPage extends StatefulWidget {
  const PembimbingLapanganDashboardPage({super.key});

  @override
  State<PembimbingLapanganDashboardPage> createState() =>
      _PembimbingLapanganDashboardPageState();
}

class _PembimbingLapanganDashboardPageState
    extends State<PembimbingLapanganDashboardPage> {
  int _currentIndex = 0; // 0: Beranda, 1: Izin, 2: Rekap, 3: Profil
  int _rekapSegment = 0; // 0: Rekap Absensi, 1: Laporan ACC
  String _izinFilter = 'all'; // 'all', 'pending', 'valid', 'rejected'
  bool _isLoading = true;

  Map<String, dynamic>? _user;
  Map<String, dynamic> _stats = {};
  List<dynamic> _siswaList = [];
  List<dynamic> _izinList = [];
  List<dynamic> _laporanList = [];
  List<dynamic> _absensiList = [];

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
    setState(() => _isLoading = true);
    final user = await ApiService.getUser();
    if (user == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
      return;
    }
    setState(() => _user = user);

    try {
      final results = await Future.wait([
        ApiService.getPembimbingLapanganDashboard(),
        ApiService.getPembimbingLapanganSiswa(),
        ApiService.getPembimbingLapanganIzin(),
        ApiService.getPembimbingLapanganLaporan(),
        ApiService.getPembimbingLapanganAbsensi(),
      ]);

      final dashData = results[0];
      final siswaData = results[1];
      final izinData = results[2];
      final laporanData = results[3];
      final absensiData = results[4];

      if (mounted) {
        setState(() {
          _stats = dashData['data'] is Map
              ? Map<String, dynamic>.from(dashData['data'])
              : {};
          _siswaList = siswaData['data'] is List ? siswaData['data'] : [];
          _izinList = izinData['data'] is List ? izinData['data'] : [];
          _laporanList = laporanData['data'] is List ? laporanData['data'] : [];
          _absensiList = absensiData['data'] is List ? absensiData['data'] : [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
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

  Future<void> _approveIzin(int id) async {
    final res = await ApiService.approveIzinLapangan(id);
    if (mounted) {
      _showSnack(
        res['message'] ?? 'Izin disetujui',
        success: res['status'] == 'success',
      );
      if (res['status'] == 'success') _loadAllData();
    }
  }

  Future<void> _rejectIzin(int id) async {
    final alasanCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _borderColor),
        ),
        title: Text(
          'Tolak Pengajuan Izin',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16.5,
            color: _textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Jika izin ditolak, status kehadiran siswa akan otomatis tercatat sebagai Alfa.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: _textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: alasanCtrl,
              decoration: InputDecoration(
                hintText: 'Masukkan alasan penolakan...',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: _textSecondary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _borderColor),
                ),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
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
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Tolak (Alfa)',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final res = await ApiService.rejectIzinLapangan(id, alasanCtrl.text);
      if (mounted) {
        _showSnack(
          res['message'] ?? 'Izin ditolak, siswa tercatat Alfa',
          success: res['status'] == 'success',
        );
        if (res['status'] == 'success') _loadAllData();
      }
    }
  }

  void _showSnack(String msg, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.plusJakartaSans()),
        backgroundColor: success ? _successText : _dangerText,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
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
          'Apakah Anda yakin ingin keluar dari akun Pembimbing Lapangan?',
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
                  MaterialPageRoute(builder: (_) => const LoginPage()),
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
              'Portal Pembimbing Lapangan untuk menampilkan QR presensi dinamis 10 detik, verifikasi izin siswa, memantau kehadiran, dan meninjau laporan ACC sekolah.',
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

  void _openQrPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PembimbingLapanganQrPage()),
    ).then((_) => _loadAllData());
  }

  void _openChatContacts() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatContactsPage()),
    ).then((_) => _loadAllData());
  }

  int get _pendingIzinCount {
    if (_stats['pending_izin'] != null) {
      return int.tryParse(_stats['pending_izin'].toString()) ?? 0;
    }
    return _izinList
        .where((i) =>
            i['status_validasi'] == null || i['status_validasi'] == 'pending')
        .length;
  }

  List<dynamic> get _filteredIzinList {
    if (_izinFilter == 'all') return _izinList;
    return _izinList.where((item) {
      final v = item['status_validasi'];
      if (_izinFilter == 'pending') return v == null || v == 'pending';
      return v == _izinFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _currentIndex == 0
          ? const Color(0xFFF1F5F9)
          : (_currentIndex == 3 ? const Color(0xFFF8FAFC) : _surfaceColor),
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
              child: _buildBody(),
            ),
      // Docked Bottom Navigation Bar 4 Tab Datar Sejajar (Beranda | Izin | Rekap | Profil)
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
                              ? Icons.fact_check_rounded
                              : Icons.fact_check_outlined,
                          label: 'Izin',
                          active: _currentIndex == 1,
                          badgeCount: _pendingIzinCount,
                          onTap: () => setState(() => _currentIndex = 1),
                        ),
                      ),
                      Expanded(
                        child: _buildNavSlot(
                          icon: _currentIndex == 2
                              ? Icons.assignment_rounded
                              : Icons.assignment_outlined,
                          label: 'Rekap',
                          active: _currentIndex == 2,
                          onTap: () => setState(() => _currentIndex = 2),
                        ),
                      ),
                      Expanded(
                        child: _buildNavSlot(
                          icon: _currentIndex == 3
                              ? Icons.person_rounded
                              : Icons.person_outline_rounded,
                          label: 'Profil',
                          active: _currentIndex == 3,
                          onTap: () => setState(() => _currentIndex = 3),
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
    int badgeCount = 0,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                icon,
                size: 22,
                color: active ? _primaryColor : _textSecondary,
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -6,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: _dangerText,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 15, minHeight: 15),
                    child: Text(
                      '$badgeCount',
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

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildHomeView();
      case 1:
        return _buildIzinView();
      case 2:
        return _buildRekapView();
      default:
        return _buildAccountView();
    }
  }

  // ─── 1. BERANDA PEMBIMBING LAPANGAN (GAYA TALENTA / LIVIN) ─
  Widget _buildHomeView() {
    final name =
        _capitalizeWords((_user?['name'] ?? 'Pembimbing Lapangan').toString());
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';
    final totalSiswa = _stats['total_siswa'] ?? _siswaList.length;
    final hadirHariIni = _stats['hadir_hari_ini'] ?? 0;
    final double topPadding = MediaQuery.of(context).padding.top;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header Menyatu + Overlapping Card 4 Kolom Angka
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Header Gradient Biru melengkung halus + aksen kotak piksel samar (8%)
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
                      // Aksen piksel samar di pojok kanan atas (opacity 8%)
                      Positioned(
                        right: -8,
                        top: topPadding - 6,
                        child: _buildPixelAccent(),
                      ),
                      Padding(
                        padding:
                            EdgeInsets.fromLTRB(20, topPadding + 16, 20, 74),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => setState(() => _currentIndex = 3),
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
                                    'PT Media Balai Nusa • Pembimbing Lapangan',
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
                              onTap: () => setState(() => _currentIndex = 1),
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
                                    if (_pendingIzinCount > 0)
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
                                            '$_pendingIzinCount',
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

              // Overlapping Card: 4 Kolom Angka Sejajar + Strip QR Cepat
              Container(
                margin: EdgeInsets.fromLTRB(20, topPadding + 82, 20, 0),
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderColor.withOpacity(0.8)),
                  boxShadow: [
                    BoxShadow(
                      color: _textPrimary.withOpacity(0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 16),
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
                                value: '$hadirHariIni',
                                label: 'Hadir',
                                color: _successText,
                              ),
                            ),
                            const VerticalDivider(
                                width: 1, thickness: 1, color: _borderColor),
                            Expanded(
                              child: _buildOverlapStatItem(
                                value: '$_pendingIzinCount',
                                label: 'Izin Pending',
                                color: _warningText,
                              ),
                            ),
                            const VerticalDivider(
                                width: 1, thickness: 1, color: _borderColor),
                            Expanded(
                              child: _buildOverlapStatItem(
                                value: '${_laporanList.length}',
                                label: 'Laporan ACC',
                                color: _textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: _borderColor),
                    // Strip tipis tombol cepat QR
                    Material(
                      color: _softTint.withOpacity(0.6),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(15),
                      ),
                      child: InkWell(
                        onTap: _openQrPage,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(15),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 11),
                          child: Row(
                            children: [
                              const Icon(Icons.qr_code_2_rounded,
                                  size: 18, color: _primaryColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tampilkan QR Presensi Hari Ini',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryColor,
                                  ),
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 19, color: _primaryColor),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Menu Cepat 4 Kolom dalam Kartu Putih (Warna Duotone Lembut)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.fact_check_outlined,
                    label: 'Verifikasi Izin',
                    iconColor: const Color(0xFFD97706),
                    bgColor: const Color(0xFFFEF3C7),
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                ),
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Chat Siswa',
                    iconColor: const Color(0xFF059669),
                    bgColor: const Color(0xFFD1FAE5),
                    onTap: _openChatContacts,
                  ),
                ),
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.co_present_outlined,
                    label: 'Rekap Absensi',
                    iconColor: const Color(0xFF0284C7),
                    bgColor: const Color(0xFFE0F2FE),
                    onTap: () => setState(() {
                      _rekapSegment = 0;
                      _currentIndex = 2;
                    }),
                  ),
                ),
                Expanded(
                  child: _buildQuickMenuItem(
                    icon: Icons.assignment_turned_in_outlined,
                    label: 'Laporan ACC',
                    iconColor: const Color(0xFF7C3AED),
                    bgColor: const Color(0xFFEDE9FE),
                    onTap: () => setState(() {
                      _rekapSegment = 1;
                      _currentIndex = 2;
                    }),
                  ),
                ),
              ],
            ),
          ),

          // Kartu Siswa Bimbingan
          Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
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
                      'Siswa Bimbingan',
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
                        '${_siswaList.length} Siswa',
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
                if (_siswaList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: _softTint,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.people_outline_rounded,
                              color: _primaryColor, size: 24),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada siswa bimbingan',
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
                    padding: EdgeInsets.zero,
                    itemCount: _siswaList.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final s = _siswaList[index];
                      final sName =
                          _capitalizeWords((s['name'] ?? '-').toString());
                      final sSchool = _capitalizeWords(
                          (s['asal_sekolah'] ?? s['email'] ?? '-').toString());
                      final kehadiran = s['kehadiran_hari_ini'];
                      final statusHariIni = kehadiran != null
                          ? (kehadiran['status'] ?? 'Hadir').toString()
                          : 'Belum Absen';

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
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
                                  fontWeight: FontWeight.w700,
                                  color: _primaryColor,
                                  fontSize: 15,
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
                                  Text(
                                    sSchool,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: _textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildStatusBadge(statusHariIni),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () {
                                if (s['id'] != null) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatPage(
                                        partnerId: s['id'],
                                        partnerName: sName,
                                        partnerSubtitle: sSchool,
                                      ),
                                    ),
                                  ).then((_) => _loadAllData());
                                }
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD1FAE5),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: Color(0xFF059669),
                                  size: 17,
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
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: _textSecondary,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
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
              child: Icon(icon, color: iconColor, size: 23),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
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

  // ─── 3. VERIFIKASI IZIN & SAKIT ───────────────────────────
  Widget _buildIzinView() {
    final filtered = _filteredIzinList;
    final double topPadding = MediaQuery.of(context).padding.top;

    return Container(
      color: _bgColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header Putih Rapi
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
                  'Verifikasi Izin & Sakit',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Periksa surat bukti siswa. Penolakan otomatis tercatat Alfa.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Filter Chips Horizontal
          Container(
            color: _surfaceColor,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('all', 'Semua'),
                  const SizedBox(width: 8),
                  _buildFilterChip('pending', 'Menunggu'),
                  const SizedBox(width: 8),
                  _buildFilterChip('valid', 'Disetujui'),
                  const SizedBox(width: 8),
                  _buildFilterChip('rejected', 'Ditolak'),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: _borderColor),

          // Content / Empty State
          Expanded(
            child: filtered.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(32, 80, 32, 100),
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
                          child: const Icon(
                            Icons.assignment_turned_in_outlined,
                            color: _textSecondary,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Belum ada pengajuan izin',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pengajuan izin atau sakit dari siswa akan muncul di sini untuk Anda verifikasi.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: _textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 100),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: _borderColor),
                    itemBuilder: (_, index) {
                      final izin = filtered[index];
                      final id = izin['id'] as int;
                      final status = (izin['status'] ?? 'Izin').toString();
                      final validasi = izin['status_validasi'];
                      final isPending =
                          validasi == null || validasi == 'pending';
                      final siswaName = _capitalizeWords(
                          (izin['user']?['name'] ?? izin['nama_siswa'] ?? '-')
                              .toString());

                      return Container(
                        color: _surfaceColor,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: _softTint,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    status.toLowerCase() == 'sakit'
                                        ? Icons.local_hospital_outlined
                                        : Icons.event_busy_outlined,
                                    color: _primaryColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        siswaName,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: _textPrimary,
                                        ),
                                      ),
                                      Text(
                                        (izin['tgl_absen'] ?? '-').toString(),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.5,
                                          color: _textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _buildStatusBadge(status),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              (izin['keterangan'] ?? '-').toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF334155),
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (isPending)
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _dangerText,
                                        side: const BorderSide(
                                            color: _dangerText),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () => _rejectIzin(id),
                                      child: Text(
                                        'Tolak (Alfa)',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _primaryColor,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () => _approveIzin(id),
                                      child: Text(
                                        'Setujui (ACC)',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: validasi == 'valid'
                                      ? _successBg
                                      : _dangerBg,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  validasi == 'valid'
                                      ? 'Disetujui (ACC)'
                                      : 'Ditolak (Tercatat Alfa)',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: validasi == 'valid'
                                        ? _successText
                                        : _dangerText,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final active = _izinFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _izinFilter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? _primaryColor : _sectionDivider,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : _textSecondary,
          ),
        ),
      ),
    );
  }

  // ─── 5. REKAP MAGANG SISWA (UNDERLINE TAB BAR) ────────────
  Widget _buildRekapView() {
    final double topPadding = MediaQuery.of(context).padding.top;

    return Container(
      color: _bgColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header Putih + Tab Underline Menyatu
          Container(
            color: _surfaceColor,
            padding: EdgeInsets.only(top: topPadding + 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Rekap Magang Siswa',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildUnderlineTab(0, 'Rekap Absensi'),
                    ),
                    Expanded(
                      child: _buildUnderlineTab(1, 'Laporan ACC'),
                    ),
                  ],
                ),
                const Divider(height: 1, color: _borderColor),
              ],
            ),
          ),

          Expanded(
            child: _rekapSegment == 0
                ? _buildAbsensiList()
                : _buildLaporanList(),
          ),
        ],
      ),
    );
  }

  Widget _buildUnderlineTab(int index, String label) {
    final active = _rekapSegment == index;
    return InkWell(
      onTap: () => setState(() => _rekapSegment = index),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? _primaryColor : _textSecondary,
              ),
            ),
          ),
          Container(
            height: 2.5,
            color: active ? _primaryColor : Colors.transparent,
          ),
        ],
      ),
    );
  }

  Widget _buildAbsensiList() {
    if (_absensiList.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(32, 80, 32, 100),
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
          const SizedBox(height: 6),
          Text(
            'Riwayat kehadiran siswa bimbingan akan tampil di sini setelah siswa melakukan presensi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: _textSecondary,
              height: 1.45,
            ),
          ),
        ],
      );
    }

    return Container(
      color: _surfaceColor,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        itemCount: _absensiList.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: _borderColor),
        itemBuilder: (_, i) {
          final a = _absensiList[i];
          final status = (a['status'] ?? 'Hadir').toString();
          final siswaName = _capitalizeWords(
              (a['user']?['name'] ?? a['nama_siswa'] ?? '-').toString());
          final jamMasuk = (a['jam_masuk'] ?? '-').toString();
          final jamShort =
              jamMasuk.length >= 5 ? jamMasuk.substring(0, 5) : jamMasuk;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _softTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.co_present_outlined,
                      color: _primaryColor, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        siswaName,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${a['tgl_absen'] ?? '-'} • Masuk $jamShort WIB',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(status),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLaporanList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Banner Info Hijau Tipis Menyatu
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          color: _successBg,
          child: Row(
            children: [
              const Icon(Icons.verified_outlined,
                  color: _successText, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hanya menampilkan laporan yang telah di-ACC oleh Pembimbing Sekolah.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: _successText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _laporanList.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(32, 70, 32, 100),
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
                        child: const Icon(Icons.description_outlined,
                            color: _textSecondary, size: 26),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Belum ada laporan disetujui',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Laporan kegiatan siswa yang sudah di-ACC oleh Pembimbing Sekolah akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: _textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                )
              : Container(
                  color: _surfaceColor,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                    itemCount: _laporanList.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: _borderColor),
                    itemBuilder: (_, i) {
                      final l = _laporanList[i];
                      final siswaName = _capitalizeWords(
                          (l['user']?['name'] ?? l['nama_siswa'] ?? '-')
                              .toString());

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        siswaName,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: _textPrimary,
                                        ),
                                      ),
                                      Text(
                                        (l['tanggal'] ?? l['created_at'] ?? '-')
                                            .toString(),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.5,
                                          color: _textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _successBg,
                                    borderRadius: BorderRadius.circular(50),
                                  ),
                                  child: Text(
                                    'Disetujui',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: _successText,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              (l['kegiatan'] ?? l['isi_laporan'] ?? '-')
                                  .toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF334155),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ─── PROFIL (ASTRO NET • GAYA HRIS MODERN) ───────────────
  Widget _buildAccountView() {
    final String name =
        _capitalizeWords((_user?['name'] ?? 'Pembimbing Lapangan').toString());
    final String email = (_user?['email'] ?? '-').toString();
    final int totalSiswa = _stats['total_siswa'] ?? _siswaList.length;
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
                                    'Pembimbing Lapangan • Aktif',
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
                                'Perusahaan',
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
                          builder: (_) => EditProfilePage(user: _user ?? {}),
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

  Widget _buildSectionHeader(String title) {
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

  Widget _buildStatusBadge(String status) {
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
}
