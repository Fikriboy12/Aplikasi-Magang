import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'api_service.dart';
import 'notification_service.dart';

class ScanQrAbsensiPage extends StatefulWidget {
  final String? defaultTipe; // Dipertahankan untuk kompatibilitas, sistem berjalan otomatis

  const ScanQrAbsensiPage({super.key, this.defaultTipe});

  @override
  State<ScanQrAbsensiPage> createState() => _ScanQrAbsensiPageState();
}

class _ScanQrAbsensiPageState extends State<ScanQrAbsensiPage>
    with SingleTickerProviderStateMixin {
  late MobileScannerController _scannerController;
  late AnimationController _animController;
  late Animation<double> _animation;

  bool _isProcessing = false;
  bool _isFlashOn = false;
  bool _isLoadingStatus = true;
  Map<String, dynamic>? _absenHariIni;

  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _darkBg = Color(0xFF0F172A);
  static const Color _successColor = Color(0xFF059669);

  @override
  void initState() {
    super.initState();

    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _loadTodayStatus();
  }

  Future<void> _loadTodayStatus() async {
    try {
      final res = await ApiService.getAbsensi();
      if (!mounted) return;
      if (res['status'] == 'success' && res['data'] != null) {
        setState(() {
          _absenHariIni = res['data']['absen_hari_ini'];
          _isLoadingStatus = false;
        });
      } else {
        setState(() => _isLoadingStatus = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingStatus = false);
      }
    }
  }

  bool get _isAlreadyComplete =>
      _absenHariIni != null &&
      _absenHariIni!['jam_masuk'] != null &&
      _absenHariIni!['jam_keluar'] != null;

  bool get _isModePulang =>
      _absenHariIni != null &&
      _absenHariIni!['jam_masuk'] != null &&
      _absenHariIni!['jam_keluar'] == null;

  String _shortTime(dynamic raw) {
    if (raw == null) return '--:--';
    final s = raw.toString().trim();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  @override
  void dispose() {
    _animController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _processScannedCode(String rawCode) async {
    if (_isProcessing || _isAlreadyComplete) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _scannerController.stop();
    } catch (_) {}

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Memverifikasi QR Code...',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: _darkBg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Selalu kirim tipe: null agar 100% deteksi otomatis oleh sistem
    final res = await ApiService.scanQrAbsensi(
      qrToken: rawCode,
      tipe: null,
    );

    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (res['status'] == 'success') {
      if (mounted) {
        final isPulang = res['tipe'] == 'pulang';
        NotificationService.showInAppNotification(
          context,
          title: isPulang ? 'Presensi Pulang Berhasil' : 'Presensi Masuk Berhasil',
          message: res['message'] ?? 'Presensi Anda telah berhasil dicatat.',
          color: _successColor,
          icon: Icons.check_circle_outline_rounded,
        );

        Navigator.pop(context, true);
      }
    } else {
      if (mounted) {
        final isWarning =
            res['status'] == 'warning' || res['status'] == 'info';
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  isWarning
                      ? Icons.info_outline_rounded
                      : Icons.error_outline_rounded,
                  color: isWarning
                      ? const Color(0xFFD97706)
                      : const Color(0xFFDC2626),
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isWarning ? 'Informasi Presensi' : 'Presensi Gagal',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: _darkBg,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              res['message'] ?? 'Terjadi kesalahan saat memproses QR Code.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                color: const Color(0xFF475569),
                height: 1.45,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: Text(
                  'Tutup',
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (res['status'] != 'info')
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _isProcessing = false;
                    });
                    _scannerController.start();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Pindai Lagi',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Camera Scanner View
          MobileScanner(
            controller: _scannerController,
            onDetect: (BarcodeCapture capture) {
              final barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final code = barcode.rawValue;
                if (code != null && code.isNotEmpty) {
                  _processScannedCode(code);
                  break;
                }
              }
            },
          ),

          // 2. Overlay & Viewfinder
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double scanSize = constraints.maxWidth * 0.72;
                final double left = (constraints.maxWidth - scanSize) / 2;
                final double top = (constraints.maxHeight - scanSize) / 2.3;
                final Rect scanRect = Rect.fromLTWH(left, top, scanSize, scanSize);

                return Stack(
                  children: [
                    // Semi-transparent overlay with clear cutout for live camera preview
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _QrCutoutOverlayPainter(
                          cutoutRect: scanRect,
                          borderRadius: 20.0,
                          overlayColor: Colors.black.withOpacity(0.45),
                        ),
                      ),
                    ),

                    // Target Scanning Frame (Clean White Camera Frame)
                    Positioned(
                      left: left,
                      top: top,
                      width: scanSize,
                      height: scanSize,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.7),
                            width: 1.5,
                          ),
                        ),
                        child: Stack(
                          children: [
                            ..._buildCorners(Colors.white),
                            if (!_isAlreadyComplete)
                              AnimatedBuilder(
                                animation: _animation,
                                builder: (context, child) {
                                  return Positioned(
                                    top: scanSize * _animation.value,
                                    left: 14,
                                    right: 14,
                                    child: Container(
                                      height: 2.5,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(2),
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white.withOpacity(0.0),
                                            Colors.white,
                                            Colors.white.withOpacity(0.0),
                                          ],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.white.withOpacity(0.8),
                                            blurRadius: 6,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Instructions Above Frame
                    Positioned(
                      top: top - 66,
                      left: 20,
                      right: 20,
                      child: Column(
                        children: [
                          Text(
                            'Pindai QR Monitor Kantor',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Arahkan kamera ke QR Code pada layar presensi kantor',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Indikator Status Otomatis (Menggantikan 3 tombol manual)
                    Positioned(
                      top: top + scanSize + 28,
                      left: 24,
                      right: 24,
                      child: _buildAutoStatusIndicator(),
                    ),
                  ],
                );
              },
            ),
          ),

          // 3. Top Action Bar (Back Button & Torch/Flash)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          _scannerController.toggleTorch();
                          setState(() {
                            _isFlashOn = !_isFlashOn;
                          });
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isFlashOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            color: _isFlashOn ? Colors.amber : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () => _scannerController.switchCamera(),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cameraswitch_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoStatusIndicator() {
    IconData icon = Icons.login_rounded;
    Color accent = _primaryColor;
    String title = 'Mode Otomatis: Presensi Masuk';
    String subtitle = 'Sistem otomatis mencatat jam masuk saat QR dipindai';

    if (_isLoadingStatus) {
      title = 'Memeriksa status presensi...';
      subtitle = 'Mohon tunggu sebentar';
    } else if (_isAlreadyComplete) {
      icon = Icons.check_circle_outline_rounded;
      accent = _successColor;
      title = 'Presensi Hari Ini Lengkap';
      subtitle =
          'Masuk ${_shortTime(_absenHariIni?['jam_masuk'])} • Pulang ${_shortTime(_absenHariIni?['jam_keluar'])} WIB';
    } else if (_isModePulang) {
      icon = Icons.logout_rounded;
      accent = _primaryColor;
      title = 'Mode Otomatis: Presensi Pulang';
      subtitle =
          'Jam masuk tercatat pukul ${_shortTime(_absenHariIni?['jam_masuk'])} WIB';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _darkBg.withOpacity(0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCorners(Color color) {
    const double length = 26;
    const double thickness = 4;
    const double radius = 16;

    return [
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(topLeft: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(topLeft: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(topRight: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(topRight: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(bottomLeft: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(bottomLeft: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(bottomRight: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.only(bottomRight: Radius.circular(radius)),
          ),
        ),
      ),
    ];
  }
}

/// Custom painter yang membuat lubang transparan di tengah untuk kamera,
/// dan memberikan overlay gelap halus di luar area pemindaian.
class _QrCutoutOverlayPainter extends CustomPainter {
  final Rect cutoutRect;
  final double borderRadius;
  final Color overlayColor;

  _QrCutoutOverlayPainter({
    required this.cutoutRect,
    required this.borderRadius,
    required this.overlayColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Path seluruh layar
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // 2. Path area kotak pemindaian (cutout)
    final cutoutPath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        cutoutRect,
        Radius.circular(borderRadius),
      ));

    // 3. Kurangkan cutout dari background sehingga bagian tengah 100% bolong/transparan
    final overlayPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      cutoutPath,
    );

    final paint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(overlayPath, paint);
  }

  @override
  bool shouldRepaint(covariant _QrCutoutOverlayPainter oldDelegate) {
    return oldDelegate.cutoutRect != cutoutRect ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.overlayColor != overlayColor;
  }
}
