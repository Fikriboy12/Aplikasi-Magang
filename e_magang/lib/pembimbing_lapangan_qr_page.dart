import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';

class PembimbingLapanganQrPage extends StatefulWidget {
  const PembimbingLapanganQrPage({super.key});

  @override
  State<PembimbingLapanganQrPage> createState() =>
      _PembimbingLapanganQrPageState();
}

class _PembimbingLapanganQrPageState extends State<PembimbingLapanganQrPage> {
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _softTint = Color(0xFFF0F9FF);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);

  bool _isLoading = true;
  String? _qrImageUrl;
  String _dateFormatted = '';
  String _serverTime = '--:--:--';
  int _interval = 10;
  int _remainingSeconds = 10;
  List<dynamic> _recentScans = [];
  String? _errorMessage;

  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _fetchQrToken();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _fetchQrToken(silent: true);
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQrToken({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final res = await ApiService.getPembimbingLapanganQrToken();
    if (!mounted) return;

    if (res['status'] == 'success' && res['data'] != null) {
      final data = res['data'];
      setState(() {
        _qrImageUrl = data['qr_image_url'];
        _interval = int.tryParse((data['interval'] ?? 10).toString()) ?? 10;
        _remainingSeconds = _interval;
        _serverTime = (data['server_time'] ?? '--:--:--').toString();
        _dateFormatted = (data['date_formatted'] ?? '').toString();
        _recentScans =
            data['recent_scans'] is List ? data['recent_scans'] as List : [];
        _isLoading = false;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = res['message'] ?? 'Gagal memuat QR Code.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double progress =
        _interval > 0 ? (_remainingSeconds / _interval).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _surfaceColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _borderColor),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'QR Presensi Siswa',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui QR',
            icon: const Icon(Icons.refresh_rounded, color: _primaryColor),
            onPressed: () => _fetchQrToken(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchQrToken(),
        color: _primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Main QR Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderColor),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tunjukkan ke Siswa',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _textPrimary,
                                ),
                              ),
                              if (_dateFormatted.isNotEmpty)
                                Text(
                                  '$_dateFormatted • $_serverTime WIB',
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
                            color: _softTint,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Text(
                            'Dinamis 10 dtk',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // QR Image Box
                    Container(
                      width: 240,
                      height: 240,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _borderColor),
                      ),
                      alignment: Alignment.center,
                      child: _isLoading
                          ? const CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(_primaryColor),
                            )
                          : _errorMessage != null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.error_outline_rounded,
                                        color: Color(0xFFDC2626), size: 32),
                                    const SizedBox(height: 8),
                                    Text(
                                      _errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        color: _textSecondary,
                                      ),
                                    ),
                                  ],
                                )
                              : _qrImageUrl != null
                                  ? Image.network(
                                      _qrImageUrl!,
                                      key: ValueKey(_qrImageUrl),
                                      width: 210,
                                      height: 210,
                                      fit: BoxFit.contain,
                                      loadingBuilder: (ctx, child, progress) {
                                        if (progress == null) return child;
                                        return const CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  _primaryColor),
                                        );
                                      },
                                      errorBuilder: (_, __, ___) => Text(
                                        'Gagal memuat gambar QR. Periksa koneksi internet.',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12,
                                          color: _textSecondary,
                                        ),
                                      ),
                                    )
                                  : const SizedBox(),
                    ),
                    const SizedBox(height: 18),

                    // Countdown 10 detik
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'QR diperbarui otomatis dalam',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: _textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '$_remainingSeconds detik',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _primaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(_primaryColor),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Aturan Waktu Presensi
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '07:00 - 08:00',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF059669),
                                  ),
                                ),
                                Text(
                                  'Status Hadir',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    color: _textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lewat 08:00',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFD97706),
                                  ),
                                ),
                                Text(
                                  'Status Terlambat',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    color: _textSecondary,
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
              const SizedBox(height: 20),

              // Live Feed Scan Terbaru
              Text(
                'Aktivitas Scan Terbaru',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderColor),
                ),
                child: _recentScans.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 28),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.qr_code_scanner_outlined,
                                color: _textSecondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Menunggu siswa memindai QR Code...',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _recentScans.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: _borderColor),
                        itemBuilder: (_, idx) {
                          final item = _recentScans[idx];
                          final jamRaw = (item['jam'] ?? '').toString();
                          final jamShort = jamRaw.length >= 5
                              ? jamRaw.substring(0, 5)
                              : jamRaw;

                          return ListTile(
                            dense: true,
                            leading: Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: _softTint,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(Icons.check_rounded,
                                  color: _primaryColor, size: 18),
                            ),
                            title: Text(
                              (item['nama'] ?? 'Siswa').toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: _textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              (item['waktu'] ?? '').toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: _textSecondary,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _softTint,
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: Text(
                                '${item['tipe'] ?? 'Hadir'} • $jamShort',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _primaryColor,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
