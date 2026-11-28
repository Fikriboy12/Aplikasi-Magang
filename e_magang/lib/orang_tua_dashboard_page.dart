import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'edit_profile_page.dart';
import 'change_password_page.dart';

class OrangTuaDashboardPage extends StatefulWidget {
  const OrangTuaDashboardPage({super.key});

  @override
  State<OrangTuaDashboardPage> createState() => _OrangTuaDashboardPageState();
}

class _OrangTuaDashboardPageState extends State<OrangTuaDashboardPage> {
  int _currentIndex = 0; // 0: Beranda, 1: Absensi, 2: Laporan, 3: Profil
  bool _isLoading = true;

  Map<String, dynamic>? _user;
  Map<String, dynamic>? _anakData;
  Map<String, dynamic> _stats = {};
  List<dynamic> _absensiList = [];
  List<dynamic> _laporanList = [];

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
        ApiService.getOrangTuaDashboard(),
        ApiService.getOrangTuaAbsensi(),
        ApiService.getOrangTuaLaporan(),
        ApiService.getOrangTuaProfilAnak(),
      ]);

      final dashData = results[0];
      final absensiData = results[1];
      final laporanData = results[2];
      final profilData = results[3];

      final rawDash = dashData['data'] is Map
          ? dashData['data'] as Map<String, dynamic>
          : <String, dynamic>{};
      final rawStats = rawDash['stats'] is Map
          ? rawDash['stats'] as Map<String, dynamic>
          : <String, dynamic>{};
      final kehadiranStats = rawStats['kehadiran'] is Map
          ? rawStats['kehadiran'] as Map<String, dynamic>
          : <String, dynamic>{};

      final rawAbsensi = absensiData['data'];
      final List<dynamic> parsedAbsensi = rawAbsensi is Map
          ? (rawAbsensi['riwayat'] as List<dynamic>? ?? [])
          : (rawAbsensi is List ? rawAbsensi : []);

      final rawLaporan = laporanData['data'];
      final List<dynamic> parsedLaporan = rawLaporan is Map
          ? (rawLaporan['laporan'] as List<dynamic>? ?? [])
          : (rawLaporan is List ? rawLaporan : []);

      final rawProfil = profilData['data'] is Map
          ? profilData['data'] as Map<String, dynamic>
          : (rawDash['anak'] is Map
              ? rawDash['anak'] as Map<String, dynamic>
              : null);

      if (mounted) {
        setState(() {
          _stats = kehadiranStats;
          _absensiList = parsedAbsensi;
          _laporanList = parsedLaporan;
          _anakData = rawProfil;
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
          'Apakah Anda yakin ingin keluar dari akun Orang Tua?',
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
              'Portal Monitoring Orang Tua untuk memantau kehadiran harian, laporan kegiatan, dan perkembangan magang putra/putri Anda secara langsung.',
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
      // Docked Bottom Navigation Bar 4 Tab Datar (Beranda | Absensi | Laporan | Profil)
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
                              ? Icons.description_rounded
                              : Icons.description_outlined,
                          label: 'Laporan',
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
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildBerandaView();
      case 1:
        return _buildAbsensiView();
      case 2:
        return _buildLaporanView();
      default:
        return _buildAccountView();
    }
  }

  // ─── TAB 0: BERANDA ORANG TUA ─────────────────────────────
  Widget _buildBerandaView() {
    final userName =
        _capitalizeWords((_user?['name'] ?? 'Orang Tua').toString());
    final initial = userName.isNotEmpty ? userName[0].toUpperCase() : 'O';

    final anakName = _capitalizeWords(
        (_anakData?['nama_anak'] ?? _anakData?['name'] ?? '-').toString());
    final anakNim =
        (_anakData?['nis_nim'] ?? _anakData?['nim'] ?? '-').toString();
    final anakSekolah =
        _capitalizeWords((_anakData?['sekolah'] ?? '-').toString());
    final anakJurusan =
        _capitalizeWords((_anakData?['jurusan'] ?? '-').toString());

    final hadir = _stats['total_hadir'] ??
        _absensiList.where((a) => a['status'] == 'Hadir').length;
    final terlambat = _stats['total_terlambat'] ??
        _absensiList.where((a) => a['status'] == 'Terlambat').length;
    final izinSakit = ((_stats['total_izin'] ??
            _absensiList.where((a) => a['status'] == 'Izin').length) as num) +
        ((_stats['total_sakit'] ??
            _absensiList.where((a) => a['status'] == 'Sakit').length) as num);
    final alfa = _stats['total_alfa'] ??
        _absensiList
            .where((a) => a['status'] == 'Alfa' || a['status'] == 'Alpa')
            .length;

    final lastAbsensi = _absensiList.take(5).toList();
    final double topPadding = MediaQuery.of(context).padding.top;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header Menyatu + Overlapping Card Info Anak & Rekap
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
                                    userName,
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
                                    'Portal Orang Tua • PT Media Balai Nusa',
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Overlapping Card: Profil Anak + 4 Kolom Angka Kehadiran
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
                    // Info Anak
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
                              anakName.isNotEmpty && anakName != '-'
                                  ? anakName[0].toUpperCase()
                                  : 'A',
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
                                  anakName,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: _textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'NIS: $anakNim${anakSekolah != '-' ? ' • $anakSekolah' : ''}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: _textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (anakJurusan != '-')
                                  Text(
                                    anakJurusan,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: _textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: _borderColor),
                    // 4 Kolom Angka Sejajar
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 14),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildOverlapStatItem(
                                value: '$hadir',
                                label: 'Hadir',
                                color: _successText,
                              ),
                            ),
                            const VerticalDivider(
                                width: 1, thickness: 1, color: _borderColor),
                            Expanded(
                              child: _buildOverlapStatItem(
                                value: '$terlambat',
                                label: 'Terlambat',
                                color: _warningText,
                              ),
                            ),
                            const VerticalDivider(
                                width: 1, thickness: 1, color: _borderColor),
                            Expanded(
                              child: _buildOverlapStatItem(
                                value: '$izinSakit',
                                label: 'Izin/Sakit',
                                color: _primaryColor,
                              ),
                            ),
                            const VerticalDivider(
                                width: 1, thickness: 1, color: _borderColor),
                            Expanded(
                              child: _buildOverlapStatItem(
                                value: '$alfa',
                                label: 'Alfa',
                                color: _dangerText,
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

          // Kartu Ringkasan Laporan Anak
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
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.description_outlined,
                    color: _primaryColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Laporan Harian',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: _textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_laporanList.length} Laporan Terkirim',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => _currentIndex = 2),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _softTint,
                    foregroundColor: _primaryColor,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: const Size(0, 36),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Lihat',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Kartu Kehadiran Terbaru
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
                      'Kehadiran Terbaru',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    if (_absensiList.isNotEmpty)
                      InkWell(
                        onTap: () => setState(() => _currentIndex = 1),
                        child: Text(
                          'Lihat Semua',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _primaryColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (lastAbsensi.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 22),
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
                          child: const Icon(Icons.calendar_today_outlined,
                              color: _primaryColor, size: 22),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada riwayat kehadiran anak',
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
                    itemCount: lastAbsensi.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (_, i) => _absensiFlatRow(lastAbsensi[i]),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 1: ABSENSI ANAK ──────────────────────────────────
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
                  'Riwayat Absensi Anak',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pantau kehadiran masuk dan pulang anak selama masa magang.',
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
                        'Belum ada data absensi anak',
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
                      itemBuilder: (_, i) => _absensiFlatRow(_absensiList[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _absensiFlatRow(Map<String, dynamic> a) {
    final status = (a['status'] ?? 'Hadir').toString();
    final jamMasuk = (a['jam_masuk'] ?? '--:--').toString();
    final jamKeluar = (a['jam_keluar'] ?? '').toString();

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
                  (a['tanggal_formatted'] ??
                          a['tanggal'] ??
                          a['tgl_absen'] ??
                          '-')
                      .toString(),
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Masuk: $jamMasuk${jamKeluar.isNotEmpty && jamKeluar != '-' ? ' • Pulang: $jamKeluar' : ''}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildStatusBadge(status),
        ],
      ),
    );
  }

  // ─── TAB 2: LAPORAN HARIAN ANAK ───────────────────────────
  Widget _buildLaporanView() {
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
                  'Laporan Harian Anak',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pantau kegiatan harian anak selama melaksanakan magang.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _laporanList.isEmpty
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
                          child: const Icon(Icons.description_outlined,
                              color: _textSecondary, size: 26),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Belum ada laporan harian',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Laporan kegiatan harian yang dikirim oleh anak Anda akan tampil di sini.',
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
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _laporanList.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: _borderColor),
                      itemBuilder: (_, i) {
                        final l = _laporanList[i];
                        final status = (l['status'] ?? 'pending').toString();

                        Color bText = _warningText;
                        Color bBg = _warningBg;
                        String bLabel = 'Menunggu';
                        if (status == 'approved') {
                          bText = _successText;
                          bBg = _successBg;
                          bLabel = 'Disetujui';
                        } else if (status == 'rejected') {
                          bText = _dangerText;
                          bBg = _dangerBg;
                          bLabel = 'Ditolak';
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (l['tanggal_formatted'] ??
                                              l['tanggal'] ??
                                              l['created_at'] ??
                                              '-')
                                          .toString(),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                        color: _textPrimary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: bBg,
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: Text(
                                      bLabel,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: bText,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                (l['kegiatan'] ?? l['isi_laporan'] ?? '-')
                                    .toString(),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: const Color(0xFF334155),
                                  height: 1.45,
                                ),
                              ),
                              if (l['foto_url'] != null ||
                                  l['foto'] != null ||
                                  l['foto_kegiatan'] != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.photo_camera_outlined,
                                        size: 14, color: _textSecondary),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Dokumentasi foto kegiatan terlampir',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        color: _textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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

  // ─── TAB 3: PROFIL ────────────────────────────────────────
  Widget _buildAccountView() {
    final String name =
        _capitalizeWords((_user?['name'] ?? 'Orang Tua').toString());
    final String email = (_user?['email'] ?? '-').toString();
    final String anakName = _capitalizeWords(
        (_anakData?['nama_anak'] ?? _anakData?['name'] ?? '-').toString());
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
                              name.isNotEmpty ? name[0].toUpperCase() : 'O',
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
                                    'Orang Tua / Wali • Aktif',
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Siswa Magang',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                anakName,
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
                                'Lokasi Magang',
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
                                  color: _primaryColor,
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
        ),
      ],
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
