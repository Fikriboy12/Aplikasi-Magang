import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'absensi_page.dart';
import 'laporan_page.dart';
import 'sertifikat_page.dart';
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
  int _currentIndex = 0; // 0: Beranda, 1: Akun
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _pendaftaran;
  String _statusMagang = 'loading';
  int _totalKehadiran = 0;
  int _totalLaporan = 0;
  bool _isLoading = true;
  List<dynamic> _recentActivity = [];

  int _unreadNotificationsCount = 0;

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

      if (mounted) {
        setState(() {
          if (statusRes['status'] == 'success' && statusRes['data']['pendaftaran'] != null) {
            _pendaftaran = statusRes['data']['pendaftaran'];
            _statusMagang = _pendaftaran!['status_pendaftaran'] ?? 'pending';
          } else {
            _statusMagang = 'belum mendaftar';
          }

          if (absensiRes['status'] == 'success' && absensiRes['data']['riwayat'] != null) {
            _totalKehadiran = (absensiRes['data']['riwayat'] as List).length;
          }

          if (laporanRes['status'] == 'success' && laporanRes['data'] != null) {
            _totalLaporan = (laporanRes['data'] as List).length;
            // Get last 2 reports for activity feed
            final list = laporanRes['data'] as List;
            _recentActivity = list.take(2).toList();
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

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Keluar Aplikasi', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        content: Text('Apakah Anda yakin ingin keluar dari akun Anda?', style: GoogleFonts.plusJakartaSans()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontWeight: FontWeight.w600)),
          ),
          TextButton(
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
            child: Text('Keluar', style: GoogleFonts.plusJakartaSans(color: Colors.redAccent, fontWeight: FontWeight.bold)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Informasi Magang', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
          content: Text('Anda belum memiliki data pendaftaran magang yang aktif.', style: GoogleFonts.plusJakartaSans()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK', style: GoogleFonts.plusJakartaSans(color: const Color(0xFF3CB9E0), fontWeight: FontWeight.bold)),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.7,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3CB9E0).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.school_rounded, color: Color(0xFF3CB9E0), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Informasi Magang',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildModernInfoRow(Icons.business_rounded, 'Instansi / Sekolah', univ),
              _buildModernInfoRow(Icons.account_tree_outlined, 'Jurusan', jurusan),
              _buildModernInfoRow(Icons.workspace_premium_outlined, 'Program Studi', prodi),
              _buildModernInfoRow(Icons.date_range_rounded, 'Tanggal Mulai', start),
              _buildModernInfoRow(Icons.event_available_rounded, 'Tanggal Selesai', end),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3CB9E0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                child: Text(
                  'Selesai',
                  style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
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
          Icon(icon, size: 20, color: const Color(0xFF94A3B8)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    color: const Color(0xFF1E293B),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Tentang Aplikasi', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3CB9E0).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.rocket_launch_rounded, size: 48, color: Color(0xFF3CB9E0)),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                'E-Magang Mobile',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF0F172A)),
              ),
            ),
            Center(
              child: Text(
                'Versi 1.0.0',
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Aplikasi E-Magang PT. Media Balai Nusa astro net dikancang untuk memberikan integrasi absensi, pelaporan harian, dan penerbitan sertifikat secara dinamis dan profesional.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.5, color: const Color(0xFF475569)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: GoogleFonts.plusJakartaSans(color: const Color(0xFF3CB9E0), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF3CB9E0);
    const accentColor = Color(0xFF0F172A);
    const lightGrey = Color(0xFFF0F9FF);

    return Scaffold(
      backgroundColor: lightGrey,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(primaryColor)))
          : Stack(
              children: [
                // Main Content
                Positioned.fill(
                  child: RefreshIndicator(
                    onRefresh: _loadDashboardData,
                    color: primaryColor,
                    child: _currentIndex == 0
                        ? _buildHomeView(primaryColor, accentColor)
                        : _buildAccountView(primaryColor, accentColor),
                  ),
                ),

                // Floating Bottom Navigation Bar (EdLink / Premium Style)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  child: Container(
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white.withOpacity(0.5)),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        )
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildFloatingNavItem(0, Icons.grid_view_rounded, 'Beranda', primaryColor),
                        _buildFloatingNavItem(1, Icons.account_circle_rounded, 'Profil', primaryColor),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildFloatingNavItem(int index, IconData icon, String label, Color primaryColor) {
    final isSelected = _currentIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? primaryColor : const Color(0xFF94A3B8),
              size: 24,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: primaryColor,
                ),
              )
            ]
          ],
        ),
      ),
    );
  }

  String _getGreetingText() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return 'Selamat Pagi 🌅';
    } else if (hour >= 12 && hour < 15) {
      return 'Selamat Siang ☀️';
    } else if (hour >= 15 && hour < 18) {
      return 'Selamat Sore 🌇';
    } else {
      return 'Selamat Malam 🌙';
    }
  }

  // Premium Home View redone
  Widget _buildHomeView(Color primaryColor, Color accentColor) {
    const gradientStart = Color(0xFF4AC1E0);
    const gradientEnd = Color(0xFF3CB9E0);

    String formatStatusMagang(String status) {
      status = status.toLowerCase();
      if (status == 'diterima') return 'Aktif';
      if (status == 'ditolak') return 'Ditolak';
      if (status == 'pending' || status == 'proses') return 'Diproses';
      return 'Belum Daftar';
    }

    final double progress = _getProgressPercent();
    final int remaining = _getRemainingDays();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Premium Header (Halo, [User]!)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getGreetingText(),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _user?['name'] ?? 'Mahasiswa',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                        letterSpacing: -0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Profile Circle / Notification Bell
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const NotificationsListPage()),
                      ).then((_) => _loadDashboardData());
                    },
                    borderRadius: BorderRadius.circular(50),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withOpacity(0.04),
                                blurRadius: 10,
                              )
                            ],
                          ),
                          child: const Icon(Icons.notifications_none_rounded, color: Color(0xFF64748B), size: 24),
                        ),
                        if (_unreadNotificationsCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.redAccent,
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
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [gradientStart, gradientEnd]),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (_user?['name'] ?? 'M').substring(0, 1).toUpperCase(),
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                    ),
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: 24),

          // 2. Internship Progress Card (Premium widget like big apps)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [gradientStart, gradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'PT. MEDIA BALAI NUSA',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withOpacity(0.9),
                        letterSpacing: 1.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        formatStatusMagang(_statusMagang),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Progres Kelulusan Magang',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                // Custom Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(progress * 100).toInt()}% Selesai',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '$remaining Hari Tersisa',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 3. Stats row
          Row(
            children: [
              Expanded(
                child: _buildModernStatCard(
                  icon: Icons.calendar_today_rounded,
                  title: 'Kehadiran',
                  value: '$_totalKehadiran Hari',
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildModernStatCard(
                  icon: Icons.assignment_turned_in_rounded,
                  title: 'Laporan',
                  value: '$_totalLaporan Log',
                  color: const Color(0xFF6366F1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick Scan QR Presensi Kantor Shortcut Card
          Container(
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
                  blurRadius: 16,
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
                      builder: (context) => const ScanQrAbsensiPage(),
                    ),
                  ).then((_) => _loadDashboardData());
                },
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                        ),
                        child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Pindai Presensi QR',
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
                                    'Anti-Joki ✨',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Arahkan kamera ke layar monitor admin kantor',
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
          const SizedBox(height: 24),

          // 4. Services Section (Grid redesign with premium icons)
          Text(
            'Layanan & Fitur',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.15,
            children: [
              _buildModernMenuButton(
                icon: Icons.co_present_rounded,
                label: 'Absensi Harian',
                desc: 'Masuk & Pulang',
                color: primaryColor,
                gradientStart: const Color(0xFF4AC1E0),
                gradientEnd: const Color(0xFF3CB9E0),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AbsensiPage()),
                  ).then((_) => _loadDashboardData());
                },
              ),
              _buildModernMenuButton(
                icon: Icons.article_rounded,
                label: 'Laporan Harian',
                desc: 'Kegiatan Magang',
                color: const Color(0xFF6366F1),
                gradientStart: const Color(0xFF818CF8),
                gradientEnd: const Color(0xFF6366F1),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LaporanPage()),
                  ).then((_) => _loadDashboardData());
                },
              ),
              _buildModernMenuButton(
                icon: Icons.workspace_premium_rounded,
                label: 'Sertifikat',
                desc: 'Cetak Kelulusan',
                color: const Color(0xFF10B981),
                gradientStart: const Color(0xFF34D399),
                gradientEnd: const Color(0xFF10B981),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SertifikatPage()),
                  ).then((_) => _loadDashboardData());
                },
              ),
              _buildModernMenuButton(
                icon: Icons.badge_rounded,
                label: 'Profil Magang',
                desc: 'Info Akademik',
                color: const Color(0xFFF59E0B),
                gradientStart: const Color(0xFFFBBF24),
                gradientEnd: const Color(0xFFF59E0B),
                onTap: _showInternshipInfo,
              ),
            ],
          ),
          const SizedBox(height: 28),

          // 5. Recent activity feed (Like real big apps)
          Text(
            'Aktivitas Laporan Terbaru',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 16),
          if (_recentActivity.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: primaryColor.withOpacity(0.1)),
              ),
              alignment: Alignment.center,
              child: Text(
                'Belum ada aktivitas laporan terbaru.',
                style: GoogleFonts.plusJakartaSans(color: const Color(0xFF94A3B8), fontSize: 13),
              ),
            )
          else
            Column(
              children: _recentActivity.map((act) {
                final status = (act['status'] ?? 'pending').toString().toLowerCase();
                Color statusColor = const Color(0xFFF59E0B);
                if (status == 'approved' || status == 'setuju') statusColor = const Color(0xFF10B981);
                if (status == 'rejected' || status == 'tolak') statusColor = const Color(0xFFEF4444);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: primaryColor.withOpacity(0.1)),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.01),
                        blurRadius: 10,
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.description_rounded, color: statusColor, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              act['kegiatan'] ?? '',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13, color: accentColor),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              act['tanggal'] ?? '',
                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Text(
                          status == 'approved' ? 'Acc' : (status == 'rejected' ? 'Ditolak' : 'Pending'),
                          style: GoogleFonts.plusJakartaSans(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  // Premium Account View redone
  Widget _buildAccountView(Color primaryColor, Color accentColor) {
    final String name = _user?['name'] ?? 'Mahasiswa';
    final String email = _user?['email'] ?? 'email@gmail.com';
    final String nim = _user?['nim'] ?? '-';

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Profile Header Card (Glowing / Premium)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: primaryColor.withOpacity(0.15)),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.04),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              children: [
                // Avatar with premium gradient border
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4AC1E0), Color(0xFF3CB9E0)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.2),
                        blurRadius: 12,
                      )
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'M',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'NIM: $nim',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  email,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Menu List Group 1: Akun
          _buildMenuSectionTitle('PENGATURAN PROFIL'),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: primaryColor.withOpacity(0.15)),
            ),
            child: Column(
              children: [
                _buildModernAccountMenuItem(
                  icon: Icons.person_rounded,
                  iconBg: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF3B82F6),
                  title: 'Edit Profil',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditProfilePage(user: _user ?? {}),
                      ),
                    ).then((value) {
                      if (value == true) {
                        _loadDashboardData();
                      }
                    });
                  },
                ),
                _buildDivider(),
                _buildModernAccountMenuItem(
                  icon: Icons.lock_rounded,
                  iconBg: const Color(0xFFF5F3FF),
                  iconColor: const Color(0xFF8B5CF6),
                  title: 'Ubah Password',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ChangePasswordPage()),
                    );
                  },
                ),
                _buildDivider(),
                _buildModernAccountMenuItem(
                  icon: Icons.school_rounded,
                  iconBg: const Color(0xFFECFDF5),
                  iconColor: const Color(0xFF10B981),
                  title: 'Informasi Pendaftaran Magang',
                  onTap: _showInternshipInfo,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Menu List Group 2: Aplikasi
          _buildMenuSectionTitle('APLIKASI'),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: primaryColor.withOpacity(0.15)),
            ),
            child: Column(
              children: [
                _buildModernAccountMenuItem(
                  icon: Icons.info_rounded,
                  iconBg: const Color(0xFFFFFBEB),
                  iconColor: const Color(0xFFF59E0B),
                  title: 'Tentang Aplikasi',
                  onTap: _showAboutApp,
                ),
                _buildDivider(),
                _buildModernAccountMenuItem(
                  icon: Icons.logout_rounded,
                  iconBg: const Color(0xFFFEF2F2),
                  iconColor: Colors.redAccent,
                  title: 'Keluar Dari Akun',
                  titleColor: Colors.redAccent,
                  onTap: _handleLogout,
                  showChevron: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF94A3B8),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildModernAccountMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    Color titleColor = const Color(0xFF1E293B),
    bool showChevron = true,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: titleColor,
        ),
      ),
      trailing: showChevron ? const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20) : null,
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.grey[100]);
  }

  Widget _buildModernStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    color: const Color(0xFF94A3B8),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernMenuButton({
    required IconData icon,
    required String label,
    required String desc,
    required Color color,
    required Color gradientStart,
    required Color gradientEnd,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [gradientStart, gradientEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              desc,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                color: const Color(0xFF94A3B8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
